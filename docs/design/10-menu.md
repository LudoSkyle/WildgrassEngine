# Feature 10 — Pause menu and options

Status: implemented.

The menu the player opens on the map, the entries a game or a plugin adds to
it, and the options: what can be set, kept on the player's machine apart from
any saved game, and the screen that sets them. The title screen also opens
the options (feature 11).

## Words

The engine writes none of its words: entries, option names and values are
keys (`wg.menu.bag`, `wg.options.text_speed`) shown through
`Wildgrass.texts.label()` (feature 5). The game gives their text in its
translations; a Studio project shows Studio's words, through translations the
Studio layer builds (feature 10 bis).

```gdscript
Wildgrass.texts.label("wg.menu.bag")   # "Sac" in French
```

## The pause menu

The player's input reads one more action, `menu` (`ui_cancel` by default, in
the `movement` config). Pressed while the player stands still, with no
screen open, no interaction under way, no map changing, and the menu
enabled, it opens the `menu` screen.

```gdscript
Wildgrass.menu.enabled = false                 # a scene keeps it shut
Wildgrass.menu.add_entry(&"pokedex", "wg.menu.pokedex", _open_dex, "has_dex", &"bag")
Wildgrass.menu.open()                          # as the key does
await Wildgrass.menu.show_screen(&"pokedex")   # an entry's screen, the menu hidden beneath
```

- `add_entry(id, text, callable, condition = "", before = &"exit")`: an
  entry, its text a key or a label, placed before another (before Exit by default; at the end if that
  one is not there). `condition` is a story condition (feature 7), checked
  each time the menu shows: an entry whose condition fails is not shown. The
  callable is awaited; it returns true to close the menu, false or nothing to
  stay in it. An id taken again replaces the entry where it stands.
- `remove_entry(id)`, `entries()` (the ids, in order), `shown()` (those whose
  condition holds).
- `show_screen(name, args)` opens a screen with the services, hides the menu
  until it closes, and waits for it.
- The engine's entries, in order:

  | Id | Text | Condition | Does |
  |---|---|---|---|
  | `pokedex` | Pokédex | the `pokedex` config's `condition` | opens `pokedex`, stays (feature 13) |
  | `pokemon` | Pokémon | `party:any` | opens `party`; closes after a move used on the map (feature 25) |
  | `bag` | Bag | `!bag_locked` | opens `bag`, stays |
  | `options` | Options | | opens `options`, stays |
  | `save` | Save | `!save_disabled` | opens `save`; closes once saved |
  | `exit` | Exit | | closes |

  The trainer card adds its own with its feature.
- `Wildgrass.menu.enabled` (true): false keeps the key from opening it; not
  saved, a scene sets it back. The story flag `save_disabled` hides Save, and
  is saved with the game; `bag_locked` hides the Bag the same way. A Studio
  project's script that locks the bag sets it (feature 22).
- `Wildgrass.menu.keep_cursor` (true, the `menu` config): false puts the
  cursor back on the first entry at each opening. It is still kept while
  an entry's screen is open.
- **An entry's own key** (`keys` of the `menu` config, entry id -> Godot
  action, none by default): on the map, that key opens the entry as if
  chosen in the menu, the menu not shown; its screen closed, the player is
  back on the map. Not while the menu is shut (`enabled`) or a screen is
  open, nor for an entry not shown now (its condition: Save with
  `save_disabled`, the Pokédex before it is given). A key held opens it
  once. An action Godot does not have is logged once. `Wildgrass.menu`:
  `keys`, `pressed_entry()`, `open_entry(id)`. Neither the reference nor
  Pokémon Mirage has such keys: a game names its own (the sample: T the
  party, P the Pokédex, K Save, I the Bag).

## The menu screen

A replaceable screen, `menu` (`WgMenuScreen`), the engine's in Godot's theme:
a column of entries against the top right corner.

- Up and down move round; confirm runs the entry; cancel closes it. The
  cursor is kept from one opening to the next while the game runs, back on
  the first entry if its entry is no longer shown.
- An entry's screen opens above the menu, which hides and waits for its
  callable; keys go to the top screen only, and wait while an entry runs.
  The entries are shown again after it, their conditions checked anew: the
  same entries keep their buttons, their words written again (the
  reference keeps its buttons through an entry; the Studio menu made its
  buttons again, 1.8 ms, now 0.13); other entries make them again.
- Its labels follow the language.
- The world stands still while it is open, as with any screen (feature 3).
- The mouse: the pointer over an entry chooses it (`cursor` sound); a left
  click on one chooses and runs it (`confirm` sound).
- Hooks, each awaited, for a scene that moves (Studio's slides, feature
  27). The engine's do their work at once:

  | Hook | When | The engine's |
  |---|---|---|
  | `_appear()` | once opened | nothing |
  | `_leave()` | before closing on cancel or Exit | nothing |
  | `_hide_for_entry()` | before an entry's screen opens | hides the menu |
  | `_show_after_entry()` | once that screen closes, the menu staying | shows the menu |

  `Wildgrass.menu.show_screen()` awaits the last two. An entry that ends
  the menu closes it without `_leave()`. Keys and the mouse wait while a
  hook runs, taken without a sound.
- A screen may take a key without the engine's sound
  (`WgScreen.take_quietly()`, called in `_on_input`); the Studio menu's
  cancel does.

## Options

```gdscript
Wildgrass.options.value(&"message_speed")       # 2
Wildgrass.options.set_value(&"volume", 80)      # applied and kept at once
Wildgrass.options.set_value(&"volume", 75, false) # applied, kept by the next write()
Wildgrass.options.add_option(&"subtitles", {"values": [false, true], "default": false, "apply": _set_subtitles})
```

An option is an id and a dictionary: `values` (an array, or a callable
giving one), `default` (among them), `apply` (a callable given the value),
and for the screen `name`, `description`, `texts` (one per value),
`slider` (true: left and right stop at the ends) and `format` (`"%d%%"`).

- **Kept on the player's machine**, in `options.json`
  (`Wildgrass.paths.user_file()`: `test_options.json` when testing), not in a
  saved game: one set of options for every game. Read at start, before the
  engine's options are added; an option added later takes its kept value
  too. Written whenever a value changes, with the values of options not
  added kept as they were. A kept value no longer among an option's values is
  logged and takes the default; a broken file is logged and the defaults
  used.
- `set_value()` refuses, logged, an unknown option or a value not among its
  values. Signal `changed(id, value)`.
- An option without values, or whose default is not among them, is refused,
  logged. One whose values are empty for now (no frames listed) keeps its
  default quietly.
- The `options` config (`config/options.json`) gives the `order` of the
  options shown (`shown()`); an id no option has is skipped, so a Studio
  project's list (its `game_options_config.json`, through the Studio layer)
  works before battles exist. By default: `message_speed`,
  `message_frame`, `music_volume`, `effects_volume`, `cries_volume`,
  `language` (feature 15); `volume` is shown when the order names it. An
  option with fewer than two values is not shown.
- It gives the message speeds too: `message_speeds`, each times the
  `dialogue` config's letters per second, the slowest first (0.5, 1, 2 by
  default), and `message_speed`, the one a player starts with (2). Not
  positive numbers, or none, are logged and the engine's used; a first
  speed past them is logged and brought back to the nearest.
- **A Studio project's** (Ludovic's choice): its order, its one `volume`
  shown as the music's, the effects' and the cries' (the engine keeps the
  three apart), its `screen_scale` not at all (below), and `language`
  last, after Studio's rows (Studio has none; shown, as any option, only
  when the game offers more than one language); its speeds 1, 2, 3 at 60 letters a second, the third
  at first, as the reference (60, 120, 180 letters a second). The Studio
  layer gives them, the `dialogue` config's 60 letters a second with them;
  the map importer writes them into `options.json` and `dialogue.json`
  (their other fields kept), for an imported game runs without the layer.
- `text_of(id)`: the value's text, else its format, else the value.
- `was_kept(id)`: the player's machine holds a value for it, read or
  written; the title asks the language at first launch only when none was
  kept (feature 11).
- The engine's options, with Studio's ids; names, descriptions and value
  texts are labels:

  | Id | Values | Applies to |
  |---|---|---|
  | `message_speed` | 1 to the config's speeds (three: slow, normal, fast; others their number), its `message_speed` | `Wildgrass.dialogue.letters_per_second`: the `dialogue` config's × the speed's (0.5, 1, 2) |
  | `message_frame` | the `frames` of the `dialogue` config (`{"style", "name"}`; none by default) | `Wildgrass.dialogue.style` |
  | `volume` | 0 to 100 by 1, a slider (100), as Studio's | the volume of the `Master` audio bus, muted at 0 |
  | `music_volume`, `effects_volume`, `cries_volume` | the same | the `Music`, `Effects`, `Cries` buses (feature 15) |
  | `language` | the choosable languages (feature 5), by their names | `Wildgrass.texts.language` |
  | `auto_run` | on, off (off), as the reference lists them | `Wildgrass.walkers.auto_run`: the player runs as it walks, the run action not held; shown only when the order names it (not by default, nor in Studio's order) |

  Studio's `screen_scale` has no engine option: the window is resized by
  hand, the game keeping its proportions with bars (the `display` config,
  feature 0). `battle_animation` comes with battles' animations.
  `battle_style` (feature 33, step 7c): "Switch" or "Set", "Switch" first
  and at first, shown after the message frame; "Switch" asks the player
  to switch when the trainer's Pokémon fainted (`Wildgrass.battles.offers_switch`).

## The options screen

A replaceable screen, `options` (`WgOptionsScreen`), the engine's in Godot's
theme: a row per option shown, its name and its value, and the description
of the option under the cursor below.

- Up and down move, stopping at the ends; left and right change the value,
  wrapping round, a slider stopping at its ends. Each change applies at
  once, its row's value written again; the options are kept once, as the
  screen closes. The reference updates one button and writes nothing; the
  screen wrote the file and every row again at each step of a slider held
  (0.7 to 3.6 ms a step, 0.02 now). There is no undo. Cancel closes it.
  Keys held repeat (the dialogue config's `repeating`).
- Sounds, as the reference's: moving plays `cursor`; a key that changes
  nothing (the cursor at an end, confirm on another option than the frame)
  plays none; a value that cannot change (a slider at its end) plays
  `buzzer`.
- Confirm on `message_frame` says a sample message in that frame
  (`frame_sample_text`); empty, it says the frame's name, as the
  reference does (Studio's look).
- For a look: the rows, a value and the cursor are drawn by
  `_show_rows()`, `_show_value(row)` and `_show_cursor()`, the engine's
  filling its `Tree`; `name_of(id)`, `value_text_of(id)` and
  `description_of(id)` give their words (Studio's look, feature 27).
- A language changed, by the screen or otherwise, the rows are written again
  in it.
- `Wildgrass.screens.open(&"options")`; the menu and the title open it.

The screens that cover the whole screen (the bag, the choice of a game, the
options) have an opaque background: Godot's default panel shows what lies
beneath.

## Later

- `battle_animation`: with battles' animations.
- The trainer card entry, Pokémon and Pokédex entries: with their features.
- Keys held to scroll a list: with the screens that need it.
- Back to the title from the menu: a game adds the entry (feature 11).

## Tests

Entries, options, configs, texts and screens are built by the tests, which
keep their options in a file of their own; input is simulated with Godot's
input actions.
Covered: entries placed and replaced, removed, their conditions, the key opening the
menu, a menu shut, opening over a screen, moving round, the cursor kept and
falling back, entries awaited with keys waiting, closing or staying and shown
again (the same entries keeping their buttons, others making them again), the bag and the options opening above with the menu hidden, saving
closing the menu once saved only, labels following the language, the
engine's services; options applied and kept, coming back on the next launch,
a change not kept waiting for a write, the screen writing its row's value
only and keeping the options as it closes,
wrong options and values, kept values no longer allowed, an option with no
values kept quiet, unknown ones kept,
a broken file, the order and what is skipped, value texts, formats, the
engine's options on the dialogue, the sound and the language, the
message speeds from the config (four with their numbers, three with their
words, wrong ones and a first one past them said), Studio's order and
speeds through the layer and written by the importer, frames
without a style; the options screen's rows, descriptions, moving, values
round and sliders stopping, the value column, the language changed, the
frame sample and the frame's name, no sound for a key that changes nothing
and the buzzer at a slider's end, the menu opening it, opaque backgrounds,
the engine's services;
the pointer choosing and running with its sounds and waiting for a key
taken, keys taken quietly while an entry runs, a locked bag, the cursor
not kept, the menu config's default; an entry's key opening it from the
map with the menu not shown, not for an entry hidden, a screen open or the
menu shut, held, an action unknown said once, the keys taken from the
config.
