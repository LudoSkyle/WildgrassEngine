# Feature 35 — The trainer card and badges

Status: agreed (Ludovic, 10/12); implemented. Studio's card is built from the reference's code: its places wait for Studio's pictures.

The player's own card, opened from the pause menu: who they are, since
when, how long they have played, their money and their badges. Badges are
also what the save cards and the money lost in battle count. The engine
has neither: the menu has no card entry, and a badge is a story value a
game names in the `battle` config (`badges_variable`, empty by default).

Two pull requests, in this order:

| # | Piece | What it brings |
|---|---|---|
| 1 | **Badges** | the trainer's badges, saved; conditions; the save cards and the money lost count them; Studio's scripts give and read them |
| 2 | **The card** | the menu's `trainer_card` entry and its screen, the engine's and Studio's look |

## What the reference does

### Its data

The trainer object, made at a new game, saved with it:

- **Name and id**: the boy's and the girl's, the played one shown. The
  engine already has them (`Wildgrass.trainer`, `shown_id()`).
- **Start time**: the computer's clock, in seconds, when the trainer is
  made. Never changed afterwards.
- **Play time**: seconds, counted from the computer's clock. Brought up to
  date when the card opens and when the game is saved.
- **Badges**: 48 booleans, 8 for each of 6 regions.
  - `set_badge(n, region = 1, value = true)` sets a badge. `n` outside
    1 to 8, or a region past 6, is logged and nothing changes. `value`
    false takes a badge back.
  - `has_badge?(n, region = 1)` reads one (`badge_obtained?` is the same).
  - `badge_counter` counts all 48 badges.
- **What reads the count**: the card; the save cards ("Badges: N",
  25:1); the money lost in a battle (`[8, 16, 24, 36, 48, 64, 80, 100,
  120][count]`, else 120).
- **Who gives badges**: event scripts only (`$trainer.set_badge(1)`). The
  reference has no event command for it. Its sound design names an
  "obtain badge" jingle, but nothing in its code plays it: an event plays
  it itself.

### The pause menu's entry

- It is fourth, after the Bag and before the Options.
- It always shows: its condition is `true`.
- Its button says the trainer's name, not a word. The engine's Studio
  menu already writes the name for an entry of id `trainer_card`, on
  icons' row 3 (SSC-002).
- Choosing it opens the card scene, which a game can replace with its
  own class.

### The card, as it draws it (320 × 240)

- **Background**:
  - the shared screen base: the drifting background and the bottom bar
    (`tcard/button_background`);
  - one key button only, the fourth: quit (`9000:115`, ": quit");
  - then `tcard/background` at (0, 0), the dark panels.
- **Player**:
  - picture: `tcard/<base>_f` or `tcard/<base>_m`, by the gender switch
    (switch 1), if that file exists; else `tcard/<base>`;
  - `<base>` is the player's appearance set (`set_appearance_set`); in
    the sample it is `player`;
  - drawn at (222, 49), centred in an 80 × 73 surface: its origin is
    ((w − 80) / 2, (h − 73) / 2), integer division. An 80 × 80 picture
    stands at (222, 46); a 96 × 96 one at (214, 38).
- **Badges**: the first 8 of region 1, as eight sprites of
  `tcard/badges` (64 × 128, 32 × 32 cells).
  - Badge `i` (0 to 7) is cell (`i % 2`, `i / 2`), at (14 + 48 × (`i % 2`),
    30 + 49 × (`i / 2`)).
  - A badge is shown only if it was won; the panels under them stay.
- **Texts**: font 0, colour 9, with the usual shadow; each is (x, y,
  width, height 16, alignment):

  | Text | Box | Written |
  |---|---|---|
  | start date | (4, 4, 0) left | `34:14` + " " + `dd/mm/YYYY` (every language) |
  | money | (225, 4, 88) right | `<money>$` (no separator, `$` written in the code) |
  | name | (217, 26, 96) centred | the trainer's name |
  | id | (217, 128, 96) left | `34:2` + " " + `%05d` of id % 100 000 |
  | badges | (122, 156, 190) left | `25:1` + " " + the count of all 48 |
  | play time | (122, 190, 190) left | `25:5` + " " + `%02d` hours + " " + `25:6` + " " + `%02d` minutes |

  In English: "Adventure started on: 09/12/2026", "1500$", "ID No.:
  04217", "Badges: 0", "Time: 01 : 05". In French: "Début de
  l’aventure : 09/12/2026", "Nº ID : 04217", "Badges : 0", "Temps de jeu :
  01 : 05".
- **Input**:
  - cancel closes the card, without a sound;
  - a click released on the quit button closes it too;
  - nothing else is taken (confirm does nothing).
  - The texts are written once at opening: the play time does not move
    while the card is open.

**How it loads and builds.** Each opening makes a new scene: the shared
base, the dark panels, the player's picture, eight badge sprites all on
the same sheet, and six texts. Pictures go through its picture cache: the
first opening reads `tcard/background`, `tcard/badges`, `tcard/<player>`
and the bar's pictures from disk; the next ones reuse them.

## What we do

### Piece 1: badges

- **They belong to the trainer**, as in the reference:
  `Wildgrass.trainer` (`WgTrainerService`) keeps them, and its `trainer`
  save part saves them.
  - The story stays the game's own state. A badge is no story flag: the
    card, the save cards and the battles read one list, not flags that
    happen to share a name.
- **Which badges exist** is a new `trainer` config (`WgTrainerConfig`):
  - `badges`: the badges' ids, in the card's order. By default `badge_1`
    to `badge_8`, the main games' eight.
- **The API**, on `Wildgrass.trainer`:
  - `give_badge(id)` and `take_badge(id)`;
  - `has_badge(id) -> bool` and `badge_count() -> int`;
  - the signal `badges_changed`.
  - An id not in the config is refused and logged once: a typo never
    becomes a ninth badge.
- **Conditions**: two story terms, read through the `story_term` hook as
  the bag's `has:` and `money:` are.
  - `badge:<id>`: that badge was won (`badge:badge_3`).
  - `badges:<n>`: at least `n` badges (`badges:3`).
  - Every condition gets them: menu entries, `WgShowIf`, talks, items.
  - **What changes for `badges >= 3`.** The wiki teaches it today as a
    story value the game sets itself. It still works that way, but it no
    longer counts the badges. The wiki's examples move to `badges:3`;
    the story's own tests keep `badges` as a plain value's name.
- **`badges_variable` goes**, as feature 7's design planned. One count
  only:
  - the save summary's `badges` becomes the trainer's count (its hook
    moves into `WgTrainerService.save_summary`; the `wildgrass_badges`
    hook id goes);
  - the money lost reads `trainer.badge_count()`.
  - This touches `battle/battles.gd` (`lose_money()`'s
    badges), `battle/battle_config.gd` (the setting) and
    `tests/battle/battle_start_end_test.gd`. Those are battles-8's
    files: the change is small, and the PR waits for theirs or follows it
    (coordinator's call).
- **An older save**, its `trainer` part without `badges`: no badges.
- **No `{badges}` placeholder** and no badge message tag: the reference has
  neither. A game writes its own "You got the Boulder Badge!".

### Piece 2: the card

- **The menu entry** `trainer_card`, text `wg.menu.trainer_card`:
  - before the Options, as the reference's;
  - shown while the `trainer` config's `card_condition` holds, empty
    (always) by default;
  - it awaits the screen `trainer_card` and comes back to the menu.
- **The start date**: the trainer gets `started`, the computer's Unix
  time when a new game is made, saved in the `trainer` part.
  - It is set through a callable a test replaces, as `random` is for
    the id.
  - An older save has none: the card writes no date (see decision 5).
- **The play time** is the clock's (`Wildgrass.clock.seconds`), as the
  save cards already show it. It is written when the card opens, as the
  reference does.
- **The money** is `Wildgrass.bag.money`, read only.
- **The engine's screen** (`WgTrainerCardScreen`, `trainer_card`,
  replaceable), plain Godot controls, no picture of its own:
  - name, id, money, badge count, play time and start date, each a label
    with its key;
  - the player's picture, from the look's `card` state (below);
  - a row of badge slots, one per id in the config, a won badge showing
    its picture.
  - Cancel closes it.
  - Its words:

    | Key | English | Values |
    |---|---|---|
    | `wg.menu.trainer_card` | {player} | the menu's entry |
    | `wg.card.id` | ID No. {id} | `{id}`: `%05d` |
    | `wg.card.money` | Money: {money} | |
    | `wg.card.badges` | Badges: {badges} | |
    | `wg.card.time` | Time: {time} | `{time}`: `h:mm`, as the save screen's |
    | `wg.card.started` | Started on {day}/{month}/{year} | each a number; a language orders them its way |
    | `wg.card.key_quit` | Back | |

- **The card's picture is the look's.** `WgPlayerLook` gains a state
  `card`, beside `walk`, `run` and the poses. It has a boy's and a girl's
  picture, and the save keeps it as it keeps the others.
  - One tool for how the player looks: the save card draws the `walk`
    sheet, the card its `card` picture.
  - Without a look, or a look without `card`: no picture (decision 2).
- **How it loads and builds.**
  - The screen's scene is read as the game starts, as every screen's
    (`screens.prepare_all()`).
  - An opening builds the screen's nodes once, then fills six labels and
    shows or hides the badges. It reads no file: the badge and player
    pictures are textures the config and the look already hold.

### The Studio layer

- **Badges**:
  - its `trainer` config lists 48 ids, `badge_1` to `badge_48`: region
    `r`'s badge `n` is `badge_<(r − 1) × 8 + n>`. The card shows the
    first 8, as the reference's.
  - `$trainer` (`studio_trainer.gd`) gets `set_badge(n, region = 1,
    value = true)`, `has_badge(n, region = 1)` and `badge_obtained`
    (Ruby's `has_badge?` and `badge_obtained?`, as the hand-written
    scripts spell them), and `badge_counter()`.
  - Out of range: logged, nothing changes, `false`, as the reference.
  - **The sample gives no badge**: no event, script or common event of
    Studio's sample calls `set_badge`. Its "Badge" is a choice's word on
    Map014 and its `surge_badge` a key item. Its card shows 0 badges and
    eight empty panels, as Studio does.
- **The look**:
  - `set_appearance_set(base)` also gives the look's `card` state:
    `interface/tcard/<base>_m` and `_f`, else `tcard/<base>` for both.
    The sample's is `player`.
  - The import copies `tcard/background`, `tcard/badges`, and each
    `tcard/*` the characters name (SLK-002).
- **`WgStudioTrainerCardScreen`** draws the card as the reference does:
  every place, cell, colour and format of the table above.
  - Its words are Studio's lines: `wg.card.started_word` 100034:14,
    `wg.card.id_word` 100034:2, `wg.card.badges_word` 100025:1,
    `wg.card.time_word` 100025:5, `wg.card.time_separator` 100025:6 and
    the quit key 9000:115.
  - Formats written in the code, as the reference's: `dd/mm/YYYY`,
    `%05d`, `%02d`, `<money>$`.
  - Built as the game starts (SSC-021): its first opening reads nothing.
  - Cancel closes it without a sound; a click released on the quit
    button closes it (decision 4).
  - It opens and closes as Studio's other screens do from the menu
    (SSC-001, SSC-006).
- **The menu entry**: Studio's menu already draws `trainer_card` (row 3,
  the name). Its condition stays empty: always.

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| A badge is a number: `set_badge(3)` says nothing of which. A typo (`set_badge(9)`) is logged only at run time. | Badges are named in a config; an unknown id is refused and logged once. Studio's numbers map to the same list. |
| The count adds all six regions, but the card draws only region 1's: 3 badges of region 2 read "Badges: 3" beside eight empty panels. | The same count (the reference's number stays exact); the engine's screen shows every listed badge. |
| `$` and the date's order are written in the code: "1500$" and day/month/year in every language. | Studio's look keeps them (what Studio shows). The engine's screen takes them from its keys (`{money}`, `{day}/{month}/{year}`). |
| The play time counts the computer's clock, menus and pauses included. | The game's clock, as the save cards already do (feature 9). |

These go to the list of the reference's faults.

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `trainer` config `badges` | `badge_1` … `badge_8` | `badge_1` … `badge_48` (6 × 8) | its own ids, if it has badges (none yet) |
| `trainer` config `card_condition` | empty: always | empty: always | `"0"` hides the entry, if Mirage has no card |
| screen `trainer_card` | `WgTrainerCardScreen` | `WgStudioTrainerCardScreen` | its own, or none |
| look's `card` picture | none | `tcard/<base>_m`/`_f` | — |
| `wg.card.*`, `wg.menu.trainer_card` | keys, words from the game | the Studio lines above | its own words |
| `battle` config `badges_variable` | removed | — | — |

Mirage's docs have no card. Its save card shows badges, always 0: its
badges, once it has any, come through the same API.

## Decisions for Ludovic

1. **Badges by id in a config.**
   - Proposed: `trainer` config `badges`, ids, `badge_1` to `badge_8` by
     default; `give_badge(&"badge_3")`; Studio's 48 ids.
   - Else: numbers as the reference (`give_badge(3)`), with no list and
     no check.
2. **The engine's card picture.**
   - Proposed: from the look's `card` state; none without it.
   - Else: two pictures exported on the engine's screen (`boy_picture`,
     `girl_picture`) used when the look has none.
3. **The badges' pictures on the engine's screen.**
   - Proposed: a dictionary of pictures by id exported on the screen
     (set in its scene, read with it as the game starts); a badge with
     none shows an empty slot.
   - Else: a conventional path, `graphics/badges/<id>.png`, read as the
     game starts.
4. **The quit button takes a click** on Studio's card, as the reference's
   does.
   - Proposed: yes, the one exception to "Studio's screens take keys
     only" (27's leftover), since the card has a single button.
   - Else: keys only, with the other screens, until "the mouse on
     Studio's screens".
5. **An older save's start date.**
   - Proposed: none, and the card writes no date.
   - Else: the date it was loaded, written into the save.
6. **`badges >= 3` in the wiki becomes `badges:3`.**
   - Proposed: yes; a story value named `badges` is the game's own
     again.
   - Else: the trainer also writes its count into the story value
     `badges`. That is two copies of one number.

## Not here

- **Studio's variable 1** (the player's id) is not held by the engine;
  the sample's events never read it.
- **The Hall of Fame's play time**: with the Hall of Fame.
- **The badge jingle**: configured (`obtain_badge`), never played by the
  reference's code. An event plays it, as the sample's audio config
  already allows.
- **Regions**: the card shows the first 8 ids. A game with more draws
  them in its own screen.
- **A world map, a friend code, a Pokédex line**: not on the reference's
  card.

## Tests

- **Piece 1, the engine**:
  - give, take, has, count;
  - an unknown id refused and logged once;
  - a badge given twice counts once;
  - saved and restored; an older `trainer` part gives none;
  - `badge:`, `badges:` (0, at, above, a wrong number);
  - the save summary's `badges`;
  - the money lost by the count (moved test).
- **Piece 1, Studio**:
  - `set_badge` region 1 and 2;
  - `value` false;
  - out of range (n 0, 9, region 7): logged, nothing;
  - `has_badge` and `badge_counter`;
  - the 48 ids.
- **Piece 2, the engine**:
  - the entry before the Options, always shown, its condition;
  - the screen's labels and values; the date from an injected time;
  - an older save: no date;
  - badges shown and hidden;
  - the look's `card` picture, a boy's and a girl's, and none;
  - cancel closes, back to the menu;
  - nothing read at opening.
- **Piece 2, Studio**:
  - each node's place, cell, colour and text in English and French
    (start date, money, id `%05d`, "Time: 01 : 05");
  - the player's picture's origin for 80 × 80 and 96 × 96;
  - `set_appearance_set` giving `card` (`_m`/`_f`, the bare fallback);
  - the click on quit;
  - built as the game starts.
- **Both**: the menu's order and its cursor tests move with a new entry
  (`tests/menu/menu_test.gd`, `tests/studio/menu_look_test.gd` SSC-002's
  y's, MNU-003).
- **The sample**: `play.gd` opens the menu and chooses the card (the
  name's button, fourth). It checks the texts, no badge and the player's
  picture, then cancels back to the menu. Its other menu scenarios find
  entries by id: their places in the list are checked again.
- Mutations on each piece.

## Docs

- Spec: badges in `story.md`; the entry and the screen in `menus.md`;
  Studio's card in `studio-screens.md`; the keys in `texts.md`;
  `battles.md` and `save.md` lose `badges_variable`.
- Wiki:
  - a new page, "Show the trainer card", with badges;
  - `Add-a-menu-entry` (its example registers a `trainer_card` of its
    own: it becomes a town map);
  - `Set-story-flags` (`badges:3`);
  - `Tune-battles`, `Start-a-wild-battle`, `Save-the-game`,
    `Hook-into-the-engine` (`wildgrass_badges`), `Set-up-the-introduction`
    (`started`);
  - `Studio-Draw-screens-as-Studio`.
