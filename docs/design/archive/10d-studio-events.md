# Feature 10 quater — Studio events

Status: in progress. Every event and common event is written; the commands
the engine has a class for run (feature 21), messages and choices with their
words in each language, the pages' moves and the routes imposed, the others
are kept raw until it has one.

A Studio map's events are RPG Maker XP events, in `Data/MapXXX.rxdata` (Ruby
Marshal): pages, each with a condition, a graphic, a trigger and a list of
commands. The importer writes each as the engine's event (feature 21), one
to one, nothing left out.

## Reading

- `studio/marshal_reader.gd` reads Ruby's Marshal 4.8 into plain values and
  runs nothing. An object is a Dictionary (`class` and its fields without
  `@`), a self-dumped one (a `Table`) its bytes under `data`, a symbol a
  StringName; the same object met twice is the same Dictionary (a move
  route and its 509 lines).
- `MapXXX.rxdata`: `events` by id, each `name`, `x`, `y`, `pages`; Studio's
  map id is the file's number (`map019` is `Map019.rxdata`).
  `CommonEvents.rxdata`: the common events, by id.

## What the importer writes

| Studio | Engine |
|---|---|
| an event | a `WgEvent` named `Event<id>`, `event_id` its id, on its cell in the map's `Entities`, with a `WgCharacterSprite` named `Sprite`; `invisible_` in its name: `invisible_blocker`; `$` in its name: every page shows the first page's sheet, as in the reference (a trainer's pages after "spotted" name no sheet); a page calling a common event that tends a berry tree (its scripts name `Berries`): `invisible_blocker`, solid and faced (feature 28) |
| a page | a `WgEventPage`, in order |
| switch 12 on, switch 5 on | condition `switch_12, switch_5` |
| variable 3 ≥ 2 | `variable_3 >= 2` |
| self switch A | `local:A` |
| `character_name`, `direction`, `pattern`, `opacity` | `sheet` (the file copied from `graphics/characters` into `res://graphics/characters`), `direction`, `pattern`, `opacity` |
| `trigger`, `through`, `always_on_top`, `direction_fix`, `walk_anime`, `step_anime` | the same |
| `move_type`, `move_speed`, `move_frequency`, `move_route` | `move_type`, `move_speed`, `move_frequency`; with a custom route, `move_route` (see *Routes*) |
| its list | its `commands`, one to one, each with its indent |
| a common event | `res://common_events/<id>.tres`: its trigger, its switch (`switch_N`), its commands |

| Command | Engine |
|---|---|
| 0, 404, 412, 604 (ends of blocks) | `WgEventBlockEnd` |
| 106 Wait `n` | `WgEventWait`, `n / 30` s |
| 108, 408 Comment | `WgEventComment` |
| 111 Conditional Branch: switch, variable, self switch, timer, a character facing, money, item (Studio's id read as its dbSymbol), button | `WgEventIf`; an actor, an enemy, a weapon, an armor: `UNSUPPORTED`, false |
| 111 Conditional Branch: a script | `WgEventIf` `SCRIPT`, in GDScript (see *Scripts*); not written: `UNSUPPORTED`, false |
| 411 Else, 112 Loop, 413 Repeat, 113 Break, 115 Exit, 116 Erase, 117 Common Event, 118 Label, 119 Jump | `WgEventElse`, `WgEventLoop`, `WgEventRepeat`, `WgEventBreak`, `WgEventExit`, `WgEventErase`, `WgEventCallCommon`, `WgEventLabel`, `WgEventJump` |
| 121 Switches, 123 Self Switch | `WgEventSetSwitches`, `WgEventSetLocalSwitch` |
| 201 Transfer Player: a map by its id, or by variables; with or without fade | `WgEventTransfer`: the map's dbSymbol (a map not in the project: raw, counted), or the variables; `dissolve` or `none` |
| 202 Set Event Location: a cell, variables, another event | `WgEventSetEventLocation` |
| 355 Script and its 655 lines | `WgEventScript`, in GDScript (see *Scripts*); not written: raw, its 655 lines in it (a 655 with no script before it: raw) |
| 101 Show Text and its 401 lines | `WgEventSay`: its words (see *Messages*) |
| 102 Show Choices, 402 When, 403 When Cancel | `WgEventChoices` (each choice's words, its cancel), `WgEventWhen`, `WgEventWhenCancel` |
| 103 Input Number, 104 Text Options | `WgEventInputNumber`, `WgEventTextOptions` |
| 209 Set Move Route, its 509 lines | `WgEventMoveRoute`: its character and its route (see *Routes*); the 509 lines, the route's copy for RPG Maker's editor, are left out |
| 210 Wait for Move's Completion | `WgEventWaitForMoves` |
| 122 Variables: a number, a variable, random, an item's count, a character's x, y, direction, screen place, terrain tag, the map, the party, the money, the steps, the play time, the timer, the saves | `WgEventSetVariables`; an actor's or an enemy's: `UNSUPPORTED`, 0 |
| any other | `WgEventRaw`: its code and parameters, as they are |

## Messages

A message `3, 30 …` (Studio's dialog file `Data/Text/Dialogs/3.csv`, line
30) or a choice `\t[11, 27]` (file `100011.csv`, line 27) is the key
`dialogs.3.30`, `dialogs.100011.27`; words written in the event itself are
converted and kept in it. The files are read as the game reads them
(`studio_dialog_files.gd`, one reader for both): an `index` column first is
not a language, and an empty line keeps its number, so `dialogs.3.30` names
the same words as `{text:3:30}`. Each key's words, in each language of
Studio's files that Godot knows (an untranslated cell: the fallback
language's, else the first), are written into `<maps>/dialogs.csv`, a translation file the
game lists in *Project Settings → Localization* (the importer says so); its
import takes the words as written (`unescape_translations` off), as Studio's
own words may hold a backslash.

Studio's codes, in the order Studio reads them. The `[VAR …]` codes, the
branches and `[WAIT n]` are converted by `studio_codes.gd`, the one converter
the game's texts (`text_tokens`) and the engine's labels said with Studio's
words use too:

| Studio | Engine |
|---|---|
| `\\` | a backslash |
| `\v[n]` | `{value:variable_n}` |
| `\N[1]`, `\n[1]` | `{player}`; another actor `{actor_n}`, counted |
| `\p[n]` | `{party:n}`: the party's Pokémon n's name, empty without one (feature 27, step 22) |
| `\k[a]` | `{key:ui_accept}` (Studio's key names as Godot's actions) |
| `\E`, `\f[girl§boy]` | `{flag:switch_1?e|}`, `{flag:switch_1?girl|boy}` (switch 1: the player is a girl) |
| `\t[f, l]` | that line's words, in the same language, their codes read after |
| `...`, ` $` | `…`, a space that does not break |
| a text variable a script sets (`[POKE]`) | `{poke}` |
| `[VAR NAME(000n)]` | `{name_n}`, as the Studio layer reads it |
| `[VAR NUMBRNCH(000n,PPSS)]` and the text after it | `{plural_n?more\|one}`: its first `SS` letters for one, the next `PP` for more, as the reference reads them; `plural_n` set by a script's `text.set_plural` |
| `[VAR ITEMPLUR0]`, `[VAR iCOLOR2(0001)]` | nothing: the reference never sets them |
| `[VAR GENDBR(00FF,GGBB)]` and the text after it | `{flag:switch_1?girl\|boy}`: its first `BB` letters for a boy, the next `GG` for a girl |
| a message of Studio's lines alone, one a row | one key, `dialogs.<file>.<a>+<b>`, their words joined in each language |
| `:[name=Ann,2]:`, `align`, `lookto` | `[speaker=Ann][speaker_color=#…]`, `[align=…]`, `[look_to=…]` |
| `\G`, `\g` | `[money]`: the money beside the box (feature 27, step 12) |
| `:[face=x,name,opacity,mirror]:` | `[portrait=battlers/name,x,opacity]`, `mirror` added for `true`; the picture copied from Studio's `graphics/battlers/` to the game's (`import_maps.gd`, after the maps); Studio's face (feature 27, step 13) |
| `\c[n]` | `[color=#…]` (the fill row of `graphics/windowskins/_colors.png`), `\c[0]` back to the default |
| `[WAIT n]` | `[pause=n/60]` |
| `\s[b]`, `\s[i]`, `\s[r]` | `[b]`, `[i]`, back to plain |
| `\img[name,cache,dx,dy]` | `[picture=folder/name,dx,dy]`: the cache's folder of the graphics (`picture` → `pictures/`, the default, `icon` → `icons/`…), the picture copied as a face's; an unknown cache counted (feature 27, step 18) |
| `\spd[n]` | `[speed=n×60/s]`, the reference's letters a second whatever the player's speed; `\spd[0]`: `[speed]`, the player's again (feature 27, step 19) |
| `\^` | `[font_size=n]` to the end of the message, `n` Studio's font 1's size (`configs/texts_config.json`, 26): Studio's big text; without that font counted (feature 27, step 20) |
| `\d` | not shown yet: counted in the report, taken out |
| any other `[` | written as text (`[lb]`) |

## Scripts

A script command (355 and its 655 lines), a script condition, a route's
script step are written in GDScript with Studio's words (feature 22): the
project's own, written by hand (`studio/scripts/<hash>.gd`), else kept and
reported, its file to write made in `studio/scripts/to_translate/`; the
engine translates no Ruby (feature 22b). A script condition becomes a
`SCRIPT` condition; feature 21's condition kinds are written no longer.

## Routes

A route (`RPG::MoveRoute`: its list, `repeat`, `skippable`) becomes a
`WgMoveRoute`, each of its commands a `WgMoveStep` of the same number, its
parameters with it: a wait's ticks, a jump's offset, a switch, a speed, a
frequency, an opacity, a blending. A graphic's sheet is copied as a page's;
a sound effect is found in `audio/se` as Studio finds it (the name in any
case, then each extension Studio plays) and copied into `res://audio/effects`
(paths `effects`), the step naming it as written; a sound not found is
counted. A script line (45) is kept as written in the step's `original`,
not run, counted by its method (the project writes it, feature 22b).

## The report

`<maps>/events.txt`, written by each import for the maps imported: the
events and commands written, then what the engine does not run yet, by
count: each raw command by name (a script by the method it calls, its
modules and receiver dropped: `ge(2).animate_from_charset(…)` is
`animate_from_charset`), each condition and operand it cannot read. It is
the list of what to add to the engine.

On the sample project: 482 events on 21 maps, 12 203 commands, 2 087 not
run yet (sound effects, screen tones, pictures and script calls first); 100
common events; 24 sound effects copied.

**Map numbers.** A transfer by variables names its map by Studio's id: each
import writes every Studio map's id and dbSymbol into the game's map config
(`config/map.json`, `numbers`), its other fields kept.

## Checked

- Every message and choice of the sample project (1 839 keys), in English
  and French, shown through the engine's dialogue headless: the text on
  every page and the speaker agree with Studio's own steps, ported apart;
  no unknown tag. The Hub's welcome plays to its end, the question answered
  either way.

- How each of the 659 pages moves by itself (type, speed, frequency, every
  step of its route with all its values: sheets, sounds, scripts) and each of the 515 routes imposed with the 265 waits
  for them agree with the map files, read apart. Playing the Hub's arrival
  headless, the player walks its route at speed 2, through, then the
  boatman's, and the list waits for both before its first message. On
  map010 and map021, the pages' routes loop as Studio's and the random
  walkers wander at their frequency.
- Every conditional branch (603, 392 read whole) and every script (256
  written in GDScript, 1 017 kept; 148 route steps kept) agree with the
  map files, the GDScript written apart by `tools/judge/ruby2gd.py`
  (Python's own parser, the same rules). Played headless: the Hub's
  cinematic deletes itself for good with its own script;
  map020's scout sees the player three cells ahead and not one aside;
  map010's bike check sends the player on foot back with its message.
- Every transfer (90), event placed (59) and local switch set (140) of the
  sample's events and common
  events, and the map numbers the engine reads, agree with the map files
  read apart. Played headless: in through the Hub's tower door and out
  again, back below the door, its arrival page played; the Hub's arrival
  with the boatman placed. The warp pads animate through script conditions
  not run yet. Every map visited in the game: none of its 81 events moving
  by themselves moves faster than its page's frequency allows.
- The reader gives the same events, cells, names, pages, triggers and
  commands as Studio's own readable copies of the sample project's 21 maps
  (`MapXXX.rxdata.yml`).
- At the start of a game (no switch, no variable, no self switch), the page
  each of the 482 events shows and whether it blocks its cell agree with
  RPG Maker's rule (456 shown, 265 blocking).

## Tests

Map files are written by the tests (`tests/support/marshal_writer.gd`).
Covered: integers small, large and negative, UTF-8 text, symbols, objects,
hashes, an object met twice, a self-dumped one, data cut short or not
Marshal; an event and its pages (conditions, look, trigger); each command
and its parameters, the raw ones and their count; a script's method; a
page's moves and its route, every route step with its parameters, a route
imposed and the wait for it, the 509 lines left out, a route's sheets and
sound effects copied; transfers direct, by variables, to a map not in the
project; events placed each way; scripts and script conditions written
in GDScript by each rule, those kept raw, the project's translation
winning, a file to translate written once; the map numbers written beside a game's
own map config; a map's
events written into its scene, its sheets copied, the common events, the
report.
