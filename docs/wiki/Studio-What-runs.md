This page covers what the engine runs of an imported Studio project, and how it tells you what it does not run yet: the events report, the warnings while playing, and the scripts left to write.

> **Example:** after importing your project, an event that should end the game goes on. `maps/events.txt` lists `1 Game Over`, and the log said `not handled yet: command 353` when it ran: the engine has no class for that command, so you say what it does yourself, once for every map ([Event commands](Event-commands#a-command-an-import-kept)).

## Principle

The import writes **every** event, page and command of the Studio project, one to one; nothing is left out. What the engine has a class for runs. Everything else is **kept as it is and reported**, never guessed:

- a command with no engine class is a `WgEventRaw` holding its command code and parameters; running it does nothing but log once, unless your game says what that code does (`Wildgrass.events.add_command()`, see [Event commands](Event-commands#a-command-an-import-kept));
- a condition the engine cannot read is false; a value it cannot read is 0;
- a message code it cannot show is taken out of the words;
- a Ruby script is kept until you write it in GDScript ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)).

Three places tell you what waits:

| Signal | When | Says |
|---|---|---|
| `res://maps/events.txt` | written by each maps import | how many events and commands were imported, then each thing not run, by count |
| the log, channel `events` | the first time each one runs | `not handled yet: <what>`: `command <code>` for a command, the file to write for a script |
| `res://studio/scripts/to_translate/` | written by each maps import | one file per Ruby script still to write |

## Where things go

| What | Where | Format |
|---|---|---|
| The events report | `res://maps/events.txt` | text, rewritten at each maps import |
| The warnings | the log (see [Read the log](Read-the-log)) | `not handled yet: …`, level warning |
| The scripts to write | `res://studio/scripts/to_translate/<hash>.gd` | GDScript |

## Steps

1. **Import the maps** ([Studio: import a project](Studio-Import-a-project)). Its last lines say `N events, N commands, N not run yet (maps/events.txt)` and how many scripts wait.
2. **Read `res://maps/events.txt`**:

   ```
   Studio events, as the importer writes them.
   40 events on 3 maps, 900 commands.
   What the engine does not run yet, by count:
     6 Play SE: a sound with no file Godot plays
     3 script open_shop
     1 Change Battle End ME
     1 condition: script any?
     1 message: writing speed
   Scripts to translate: 12, in res://studio/scripts/to_translate/ (each to fill, then move up a folder).
   ```

   A line is a Studio command's name (`Change Battle End ME`), `script <method>` for a script not written (by the method it calls), `route script <method>` for a route's step, `condition: …` for a condition not read, `operand: …` for a value not read, `message: …` for a message code not shown.
3. **Write the scripts** of the commonest lines first, then import the maps again: their counts go down.
4. **Play**, the log open, through the maps you care about. Each `not handled yet:` line names what that event needed: `command <code>` (the codes are in the tables below), or the file of a script not written.
5. **Fill each gap your way**: an event command of the engine in its place ([Event commands](Event-commands)), a script, or a feature of your own.

## What runs

**Data and configs**: every species, type, move, ability, nature, item, zone, wild group, quest and ribbon, and Studio's configs ([Studio: import a project](Studio-Import-a-project)). Studio's trainers are not imported yet.

**Maps**: tiles at 16 px, layers and what hides whom, passages (blocked sides, bushes, counters), system tags and terrain tags as tile data, ledges, bridges and their ramps, the water and its events (see [Surf and ride a bike](Surf-and-ride-a-bike)), animated tiles, links to the maps beside them, music and ambience, the zone and its wild encounters (see [Set up tiles](Set-up-tiles), [Link two maps](Link-two-maps)).

**Events**: each a `WgEvent` (`Event<id>`) on its cell, its pages `WgEventPage`s with their conditions, sheet, trigger, moves and route ([Add an event](Add-an-event)). Their commands:

| Studio's command (code) | The engine's |
|---|---|
| Show Text (101) | `WgEventSay`, its words a key of `dialogs.csv` |
| Show Choices (102), When (402), When Cancel (403) | `WgEventChoices`, `WgEventWhen`, `WgEventWhenCancel` |
| Input Number (103), Change Text Options (104) | `WgEventInputNumber`, `WgEventTextOptions` |
| Button Input Processing (105) | `WgEventButtonInput`, every button of Studio's keys by its number |
| Wait (106), Comment (108) | `WgEventWait` (ticks / 30 s), `WgEventComment` |
| Conditional Branch (111), Else (411), ends of blocks | `WgEventIf`, `WgEventElse`, `WgEventBlockEnd` |
| Loop (112), Repeat (413), Break Loop (113), Exit (115), Label (118), Jump to Label (119) | `WgEventLoop`, `WgEventRepeat`, `WgEventBreak`, `WgEventExit`, `WgEventLabel`, `WgEventJump` |
| Erase Event (116), Call Common Event (117) | `WgEventErase`, `WgEventCallCommon` |
| Return to Title Screen (354) | `WgEventReturnToTitle` |
| Control Switches (121), Control Variables (122), Control Self Switch (123) | `WgEventSetSwitches`, `WgEventSetVariables`, `WgEventSetLocalSwitch` |
| Control Timer (124) | `WgEventTimer` |
| Change Gold (125), Change Items (126) | `WgEventChangeMoney`, `WgEventChangeItems` (the item by its number) |
| Change Windowskin (131) | `WgEventMessageStyle`, as the scripts' `game_system.windowskin_name` |
| Change Battle BGM (132), Change Battle End ME (133) | `WgEventBattleMusic`; 133 with `won`: the music once a battle is won, its file read among the `bgm` as Studio does |
| Change Save Access (134), Change Menu Access (135) | `WgEventScript`, as the scripts' `game_system.save_disabled`, `menu_disabled`: the story flags `save_disabled` and `menu_disabled`, saved |
| Change Encounter (136) | `WgEventEncounters`, saved |
| Transfer Player (201) | `WgEventTransfer`, to the map's dbSymbol or by variables |
| Set Event Location (202), Scroll Map (203) | `WgEventSetEventLocation`, `WgEventScrollMap` |
| Change Map Settings (204): its panorama, fog, battle background | `WgEventPanorama`, `WgEventMapFog` (RPG Maker's opacity, blend, zoom and drift in the engine's units, its hue ignored), `WgEventBattleBackground`; the panoramas and fogs copied beside the tilesets' (`res://maps/panoramas/`, `res://maps/fogs/`, named in lower case), the battle backgrounds into `graphics/battlebacks/`; no name, none |
| Change Fog Color Tone (205), Change Fog Opacity (206) | `WgEventFogTone`, `WgEventFogOpacity`, over the reference's duration (two frames each, at 60 a second) |
| Show Animation (207) | `WgEventCharacterAnimation`, its animation written as the moves' (`graphics/animations/<number>_<name>.tres`), its sheet and sounds copied; none (0), nothing played |
| Set Move Route (209), Wait for Move's Completion (210) | `WgEventMoveRoute`, `WgEventWaitForMoves` |
| Prepare for Transition (221), Execute Transition (222) | `WgEventFreezeScreen`, `WgEventScreenTransition` |
| Change Screen Color Tone (223), Screen Flash (224), Screen Shake (225) | `WgEventScreenTone`, `WgEventScreenFlash`, `WgEventScreenShake` |
| Show, Move, Rotate, Tone, Erase Picture (231–235) | `WgEventPicture` |
| Set Weather Effects (236) | `WgEventWeather` |
| Play BGM, BGS, ME, SE (241, 245, 249, 250) | `WgEventSound` |
| Fade Out BGM, BGS (242, 246), Memorize (247), Restore (248), Stop SE (251) | `WgEventFadeSound`, `WgEventMemorizeSound`, `WgEventRestoreSound`, `WgEventStopEffects` |
| Battle Processing (301) with Studio's wild troops 1 and 30 | `WgEventWildBattle` |
| Battle Processing (301) with another troop | `WgEventTrainerBattle` by variables 8, 35 and 36, `trainer_<number>`, no local switch changed |
| If Win, If Escape, If Lose (601–603) | `WgEventIf` of kind `BATTLE_RESULT`: won; fled or roared away; lost |
| Shop Processing (302) with its goods (605), items only | `WgEventShop` (see [Open a shop](Open-a-shop)) |
| Name Input Processing (303), Change Actor Graphic (322), for the player | `WgEventNameInput`, `WgEventPlayerGraphic`; 322 for another actor, a script giving its sheet to the one in the followers' line; 303 for another (a rival's name), the same command with its `value`, `studio_actor_<n>_name` |
| Change Actor Name (320) | a script: the player's name, or the value `studio_actor_<n>_name`, which `\N[n]` shows |
| Change Weapons, Change Armor (127, 128), Change HP to Change Equipment, Change Actor Class (311–319, 321), Abort Battle (340) | a `WgEventComment`: they do nothing in Studio's games either |
| Change Transparent Flag (208) | `WgEventPlayerTransparent`, saved |
| Call Menu Screen (351), Call Save Screen (352) | `WgEventOpenMenu`, `WgEventOpenSave`: open even while shut |
| Script (355) | `WgEventScript`, once written |

Conditions read: a weapon or an armor (never held, as in Studio), a switch, a variable, a local switch, the timer, an actor or an enemy (the party's Pokémon at that index: alive, its name, a move, its item, its ability, its status), a character's facing, the money, an item, a button, a script once written. Values read: a number, a variable, random, an item's count, an actor's or an enemy's (the party's Pokémon at that index: level, experience, HP, max HP, friendship, stats; SP and the accuracy and evasion stages 0), a character's place, facing or terrain tag, the map, the party's size, the money, the steps, the play time, the timer, the saves.

**Messages**: Studio's codes become the engine's tags and placeholders ([Show a message](Show-a-message)):

| Studio | The engine |
|---|---|
| `\v[n]` | `{value:variable_n}` |
| `\N[1]`, `\n[1]` | `{player}` |
| `\N[n]`, n past 1 | `{value:studio_actor_n_name,Blue}`: the name an event gave that actor, else its own in the project (`Actors.rxdata`) |
| `\d[v,i]` | `{daycare:variable_v,i}`: the Pokémon at `i` of the day care variable `v` holds, its species, gender and level ([Run a day care](Run-a-day-care)); one naming no variable and number is taken out, counted |
| `\p[n]` | `{party:n}`: the name of the party's Pokémon n |
| `\k[a]` | `{key:ui_accept}`: Studio's key names as Godot's actions; L, R, L2 and R2 are `button_l`, `button_r`, `button_l2`, `button_r2` |
| `\E`, `\f[girl§boy]` | `{flag:switch_1?e\|}`, `{flag:switch_1?girl\|boy}` |
| `\t[file, line]` | that line's words, in the same language |
| `\c[n]` | `[color=#…]`, from the palette `graphics/windowskins/_colors.png` |
| `\s[b]`, `\s[i]`, `\s[r]` | `[b]`, `[i]`, back to plain |
| `[WAIT n]` | `[pause=n/60]` |
| `\G`, `\g` | `[money]` |
| `:[name=Ann]:`, `align`, `lookto` | `[speaker=Ann]`, `[align=…]`, `[look_to=…]` |
| `:[face=x,name,opacity,mirror]:` | `[portrait=battlers/name,x,opacity]`, `mirror` added when true; the picture copied |
| `:[city=name]:` | `[inset=pictures/name]`; the picture copied |
| `:[can_skip]:`, `:[windowskin=m_22]:` | `[walk_away]`, `[style=m_22]`: the Studio box draws a style as the skin of its name |
| `\img[name,cache,dx,dy]` | `[picture=folder/name,dx,dy]`, the cache's folder of the graphics (`picture`, the default, `pictures/`; `icon` `icons/`; `autotile`, `tileset`; `foot_print`, `b_icon`, `poke_front`, `poke_back` the Pokédex's `footprints/`, `pokeicon/`, `pokefront/`, `pokeback/`…); the picture copied: `\img[713,icon]` is `[picture=icons/713]` |
| `\^` | `[font_size=26]` to the end of the message: Studio's big text, its font 1's size; the Studio box draws it where the reference does, its letters a line's box 4 pixels down, its line as high as the others: the next line one line height lower |
| `\spd[n]` | `[speed=n×60/s]`, Studio's speed whatever the player's: `\spd[1]` is `[speed=60/s]`; `\spd[0]` is `[speed]` |
| `[VAR PKNICK(0001)]`, `[VAR NAME(0001)]` and the other `[VAR …]` codes | `{pknick_1}`, `{name_1}`: values the scripts give; an article, a particle or an item's mark says nothing, and one space is left where it stood |
| `[VAR NUMBRNCH(…)]`, `[VAR GENDBR(…)]` | `{plural_n?more\|one}`, `{flag:switch_1?girl\|boy}` |
| a text variable a script sets (`[TEAM]`) | `{team}` |
| `...`, ` $` | `…`, a space that does not break |

The Studio box writes each text between two of these tags as wide as the reference does: a text ending in a space a pixel wider than Godot makes it, the next text after a color one pixel further right, as in Studio.

**Routes**: every step, its waits, jumps, switches, speeds, sheets and sounds; a script step once written.

**Scripts**: those written, with Studio's words.

**The follower's speech**: talked to, the line's Pokémon turns toward the player and common event 5 runs.

**Diving**: the action key with no event answering runs common event 29 on terrain tag 6 over the sea or under water, or surfing over under water off a bridge; before the surf's common event, as the reference. Without common event 29, nothing.

**Headbutt**: the action key with no event answering, the player facing a cell of system tag HeadButt (a tree to shake), runs common event 20, after the dive and before the surf, as the reference. Without common event 20, nothing.

**The followers**: switch 19 turns the line on, switch 29 Let's Go mode, variable 19 says how many of the party follow (the first alive), variable 18 how many people walk before them (the project's actors from the second on, each with its character sheet or the one a Change Actor Graphic gave it), variable 20 how many of the other party after them (the Pokémon `steal_pokemon` or `empty_and_save_party` set aside under no name). Variable 21 above 0 has the player's routes move that follower instead, the line staying where it is as the player walks, until it is 0 again and the player steps. In Let's Go mode the party screen offers Follow and Unfollow, before Give. A new game starts with the line off, as switch 19 is. After a warp, switch 22 has the line keep its places once, else switch 18 keeps it waiting on the player's cell once; each turns off. Switch 19 turned on again (Studio's doors turn it off for the warp), the line shows behind the player on a map outside, or inside with switch 18 on.

**The Move Reminder in the party screen**: with switch 47 on, the party screen offers Studio's text 9009:0 on a Pokémon with a move to be reminded of (no egg), before Follow and Give; it opens the move reminder on it. A new game starts with the line off, as switch 19 is.

**Switches and variables the engine keeps**: switch 1 is the gender played, both ways; variable 1 the player's id; variables 2 and 3 the species seen and caught, in any Pokédex; switch 24 (Strength in use) turns off at each warp; switch 53 lets the player run (its running shoes); the clock's switches 7 and 8 and variables 10 to 16 (the clock in [Studio: import a project](Studio-Import-a-project)). A game made of an imported Studio project (its script context Studio's, or made from it) gets all of these and the followers, the dive and Headbutt too, without being a Studio project itself.

**Screens**: those Studio draws, drawn as it does ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## What waits

| Kind | Reported as | Does |
|---|---|---|
| A command with no engine class: Change Party Member (129: the engine has no party of actors; use Change Actor Graphic for the player's look), Game Over (353: on purpose, the engine has no game over screen) | its name (`Game Over`) | nothing until your game does it (`add_command()`); a `WgEventRaw`, logged as `command <code>` |
| A transfer to a map not in the project | `Transfer Player to a map not in the project` | nothing |
| A sound with no file Godot plays (MIDI, a file missing), in a command or a route | `Play SE: a sound with no file Godot plays`, `route: a sound with no file Godot plays`… | nothing |
| A script not written | `script <method>` | nothing, warns with its file |
| A condition on an actor or an enemy the engine has not (`actor condition 6`), or a script not written | `condition: …` | false |
| In a message: big text without Studio's font 1, a picture from a cache with no folder, a city or a face whose picture is missing, a windowskin without a name, a key with no action (`\k[home]`, L3, R3), a line missing from Studio's file, another `:[key=…]:` | `message: …` | taken out of the words |
| In a message: an actor the project has not, or nameless | `message: an actor's name` | taken out of the words |
| In a script's text (a choice, a trainer's words): a colour Studio's palette has not | — | warns `not handled yet: …`; the text in its own colour |
| A route's script step not written | `route script <method>` | nothing; warns `a route's script to write:` and its Ruby |
| A Studio word in a script the engine cannot do yet (the party screen's other modes, a bike) | — | warns `not handled yet: …` |
| A map's music at a volume or pitch other than 100 | an import problem | played at 100 |

## Check it

Play from the editor and watch the Output: the log shows warnings at its default level (`info`); a `config/log.json` that raises the channel `events` above `warn` hides them (see [Read the log](Read-the-log)). Each warning comes once while the game runs, the first time its command runs.

## See also

- [Studio: import a project](Studio-Import-a-project): the imports, and importing again.
- [Studio: write scripts by hand](Studio-Write-scripts-by-hand): turning `script …` lines into running scripts.
- [Event commands](Event-commands): every command the engine runs.
- [Add an event](Add-an-event): pages, conditions and triggers.
