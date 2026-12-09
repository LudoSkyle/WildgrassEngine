# Feature 21 — Events

Status: in progress. Done: events, pages and their conditions, how events
start, the lists and their flow and story commands, common events, messages,
choices and numbers, moving by oneself and routes imposed, transfers,
events placed, local switches of other events, the screen and sound
commands (step 2). Next: script calls (see *In steps*).

What a map does as the player goes: characters that talk, doors that open,
scenes that play. An event stands on a cell with pages; the page shown is the
last whose condition holds, and it says how the event looks, what starts it
and the list of commands it runs. The engine runs those lists itself. It is
the model Studio's projects use (RPG Maker's), so the Studio importer writes
each event as it is, nothing left out; a Godot game writes its events in the
inspector the same way. The engine's simpler nodes (`WgTalk`, `WgSign`,
`WgDoor`, `WgItemBall`…) stay: a game uses either.

## An event

`WgEvent` (`WgWalker`), in a map's `Entities`, with a `WgCharacterSprite`
named `Sprite`:

| Field | |
|---|---|
| `pages` | `WgEventPage` resources, in order |
| `event_id` | its number on the map: what commands and conditions name |
| `invisible_blocker` | blocks and is bumped into with nothing to show |

`WgEventPage` (`Resource`):

| Field | |
|---|---|
| `condition` | a story condition (feature 7): `switch_12`, `variable_3 >= 2`, `local:A` |
| `sheet`, `direction`, `pattern` | how it looks: a character sheet, the direction it faces, the column it shows at rest; no sheet: nothing shows |
| `trigger` | `ACTION`, `TOUCH` (the player steps onto it, or into it), `EVENT_TOUCH` (as `TOUCH`; it walks into the player too), `AUTORUN`, `PARALLEL` |
| `through`, `always_on_top`, `fixed_direction`, `walk_animation`, `step_animation` | as RPG Maker's |
| `opacity` | from 0 to 1 |
| `move_type`, `move_route` | how it moves by itself: `FIXED`, `RANDOM`, `APPROACH` (toward the player), `ROUTE` (its `WgMoveRoute`) |
| `move_speed`, `move_frequency` | RPG Maker's 1 to 6: its pace, and how long it stands between moves |
| `commands` | the list it runs |

- The page is chosen again at the next frame after the story changes
  (feature 7's `changed`, once for all changes): a door's arrival page shows
  the moment its local switch is set. The same page chosen again changes
  nothing. No page: the event is not there (it neither blocks nor starts),
  but stays in the tree.
- A new page turns the event only when its direction differs from the page
  before's.
- It blocks its cell when it shows a sheet and is not `through`
  (`invisible_blocker`: even with none).
- **Starting.** Only an event on the player's level starts: it blocks on
  its level only, and starts there only, as an interactable (the reference
  lets one of a close height start too). The action key starts the event
  the player faces (`faced_cells()`, feature 4) with an
  `ACTION`, `TOUCH` or `EVENT_TOUCH` page, across a counter too, unless it
  can be stepped on (as in the reference: what starts when bumped into
  starts when faced too, a boulder pushed, an elevator's door); then an
  `ACTION` one under the player. `TOUCH` and `EVENT_TOUCH` start it when the
  player's step ends on it, if it can be stepped on (no sheet, or `through`,
  on a cell not solid); else when a step of the player toward it fails,
  whatever stopped it. `AUTORUN` starts by itself, again each time its list
  ends, as long as the page shows; an `EVENT_TOUCH` under the player too.
- **A moving event, for the action key and touch**, is on the cell its step
  goes to (`destination`) from the step's first frame, never on the one it
  leaves, as in the reference, whose characters change cell as a step
  starts: one walking away from the cell faced is not talked to, one
  walking into it is, one walking into the cell the player bumps into is
  touched. One in the air (a jump) is on no cell until it lands, as in the
  reference. An interactable a walker holds is found on its `destination`
  too.
- An event the player started faces the player while its list runs, then
  turns back, unless `fixed_direction`. Started mid-step, it ends its step
  first, then faces the player (if its list still runs). The reference
  turns it at once, so that it slides sideways into its cell; we do not.
- Not changed: an `EVENT_TOUCH` under the player, and one walking into the
  player, compare the player's own cell (the one it stands in, or leaves),
  so that such a list never starts while the player is mid-step; a
  watcher's sight, and whether an event can be stepped on, read the cell
  the event stands in, or leaves.
- Local switches `A` to `D` are its local flags (`local:A`), kept by the
  save. They are named by its number on its map (`map019/event_7:A`), so
  that a list elsewhere can set them; an event numbered 0 by its path in
  the map. Two events with one number share them.

## Moving

Moves keep RPG Maker's time: 60 ticks a second, counted from the frame's
time, whatever the frame rate.

- **Speed** `s` is `60 × 2^s / 128` cells a second (3: 3.75; 4: 7.5).
  **Frequency** `f` is how many ticks it stands between two moves by
  itself: `(40 − 2f) × (6 − f)` (3: 102; 6: none).
- A `WgMoveRoute` is a list of `WgMoveStep`, numbered as RPG Maker's 45:
  steps the four ways and the diagonals, at random, toward or away from the
  player, forward, backward; jumps; waits; turns; switches; speed,
  frequency, animations, fixed direction, through, on top, graphic,
  opacity, a sound effect, a script (feature 22). A step, a turn, a jump
  and a wait take their tick; the others run at once with the next. Its end starts it again if
  `repeat`. A step blocked is tried again until it passes, unless the route
  is `skippable`. A jump of `d` cells lasts `(10 + d − speed) × 2` ticks.
  Blending, and a script not translated, are logged.
- Two steps of the engine's own, not RPG Maker's (the reference's
  characters' `move_random_within_zone` and `move_random_within_systemtag`,
  which its routes call by script): `MOVE_RANDOM_WITHIN`, a step at random
  within `rect` (cells from the map's origin), or toward its centre when
  outside it; `MOVE_RANDOM_ON_TILE`, a step at random onto a cell whose
  tile data `tile_data` is `tile_value`, none off such a cell. A way that
  leaves the zone or the tiles is no step and no bump; a blocked way inside
  bumps without turning. Both are moves: they take their tick and stand the
  frequency after a step. `Wildgrass.events.routes.step_random_within()`
  and `step_random_on_tile()` do the same from code.
- **By itself**, as its page says, between its frequency's stops (a step,
  a jump or a turn starts its stop again); not while
  it is starting or its list holds it, nor during a warp or a screen other
  than a message.
- **A route imposed** (`WgEventMoveRoute`) replaces the moves of its
  character, the player too, until its end; then it moves as its page says.
  A new page of the event ends the route imposed on it.
  `WgEventWaitForMoves` waits until no route imposed is under way.
  `Wildgrass.events.routes.force_route(walker, route)` does the same from code.
- An `EVENT_TOUCH` event whose step into the player fails starts.

## Transfers

- **`WgEventTransfer`** takes the player to `cell` of `map` (empty: the
  map shown), counted from the map's origin; or, `by_variables`, to the map
  numbered by variable `map_variable` (the `map` config's `numbers` say
  which map a number is) and the cell of variables `x_variable` and
  `y_variable`. It then faces `direction`, or keeps its facing (zero, or
  `fixed_direction`). `transition`: `dissolve`, RPG Maker's fade (the last
  picture dissolves into the new map in 20 ticks), or `none`.
- It waits while a message is under way or a warp runs, then the list waits
  until the player has arrived; `Wildgrass.maps.transfer()` does the same
  from code. The map shown is not built again: its events keep their
  places and pages. A map or number unknown is logged once and the list
  goes on.
- The maps the pages of a map's events transfer to are read ahead once it
  shows (`maps.prepare`, feature 1): the transfer then reads no file. Not
  a transfer by variables, its map unknown until it runs.
- **On another map the list goes on**, its event forgotten: a character it
  names by number is an event of the map shown, 0 none. A local switch it
  names by number is still one of the map it started on.
- Arriving starts nothing: a `TOUCH` page under the player waits for a
  step; an `EVENT_TOUCH` one starts once the transfer is over, as it does
  when it comes under the player.
- **`WgEventSetEventLocation`** puts a character at once on `cell` of its
  map (from the map's origin), or on the cell of variables `x_variable` and
  `y_variable`, or on another character's cell, that one taking its place;
  then faces `direction` (zero: as it was).
- **`WgEventSetLocalSwitch`** sets a local switch of the event running the
  list, or of event `event` of `map` (empty: the map the list started on).

## Commands

A list of `WgEventCommand` resources, each with its `indent`, as RPG Maker
holds them; a block (a branch, a loop's body) is the commands after its
start at a greater indent, and the markers that end blocks stay in the list.

`Wildgrass.events` runs them:

- **One list at a time holds the player**: the common event wanted
  (`start_common(n)`), once no screen is open, nothing starting before it;
  else the first event starting on the map shown, by number, else a common
  event running by itself. The player reads no input until it ends.
- **Parallel lists** run beside it: each `PARALLEL` page of the map shown,
  each `PARALLEL` common event whose switch is on, again each time they end.
  A page that changes drops its parallel list; a list holding the player
  goes on to its end whatever its event's page becomes.
- The service owns the lists and advances them each frame: a list goes on
  after a warp frees its map (its event forgotten, as for a common event).
- At most 100 commands run in a frame: a loop that never waits gives the
  frame back.
- A command whose feature the engine does not have yet logs it once and
  goes on.

The set is RPG Maker's whole:

| Group | Commands |
|---|---|
| Flow | conditional branch (switch, variable, local switch, timer, money, item, character facing, script condition), else, loop, break, label, jump to label, exit, erase event, call common event, wait |
| Messages | show text, choices, input number, text options |
| Story | switches, variables (and their operations, random, character positions…), local switches, timer, money, items |
| Moving | transfer player, set event location, scroll the map, move route (every move command), wait for moves, change map settings |
| Screen | tone, flash, shake, weather, transitions, pictures (show, move, rotate, tone, erase), animations |
| Sound | BGM, BGS (play, fade, memorize, restore), ME, SE, stop SE |
| Game | battle, shop, name input, party and actor changes, menu, save, game over, back to title |

Each command is a resource a game edits in the inspector; the engine runs
each with its own services. Done:

| Command | Does |
|---|---|
| `WgEventIf` | a condition: a switch on or off, a variable against a number or a variable, a local switch, the money, an item in the bag, a character facing a way, a key held, a story condition; `WgEventElse` its other branch |
| `WgEventLoop`, `WgEventRepeat`, `WgEventBreak` | a loop and its end; a break leaves the loop it is in |
| `WgEventLabel`, `WgEventJump` | a jump to the first label of that name |
| `WgEventExit`, `WgEventErase` | end the list; remove the event until its map is built again (`Wildgrass.events.erase_forever()`: for good, its map built again leaving it out, kept by the save) |
| `WgEventWait` | seconds (RPG Maker's `n` is `n / 30` s) |
| `WgEventCallCommon` | a common event's list, then on |
| `WgEventSetSwitches`, `WgEventSetLocalSwitch` | switches `first` to `last` on or off; a local switch of the event, or of event `event` of `map` |
| `WgEventSetVariables` | set, add, subtract, multiply, divide, modulo, by a number, a variable, a random number, an item's count, a character's place or facing or terrain tag, the map, the money, the play time; floored and within ±99 999 999 as RPG Maker's |
| `WgEventSay` | a message (a text, or a key the game's translations give); the list waits until it is read. Followed at once by `WgEventChoices` or `WgEventInputNumber`, it is their question |
| `WgEventChoices`, `WgEventWhen`, `WgEventWhenCancel` | a choice and the block of each answer; `cancel` as RPG Maker's: 0 nothing, `n` the answer `n - 1` (a choice, or 4: the cancel's own block) |
| `WgEventInputNumber` | a number of `digits` digits from 0 into a variable; cancel does nothing |
| `WgEventTextOptions` | where the next messages show, with or without their frame (style `transparent`) |
| `WgEventMessageStyle` | the frame of every next message, until changed (the events' `message_style`); empty for the player's |
| `WgEventMessageWindow` | the next message alone: its frame (`style`, none when messages show without), its speaker's (`speaker_style`), and `skip`, going on once written (the dialogue's `next_message()`) |
| `WgEventMoveRoute` | a `route` imposed on a `character`; the list goes on |
| `WgEventWaitForMoves` | waits until every route imposed has ended |
| `WgEventScript` | GDScript lines in the project's script words (feature 22); the list waits until they end |
| `WgEventTransfer` | the player to a cell of a map, or of the map and cell three variables hold (see *Transfers*) |
| `WgEventSetEventLocation` | a character on a cell, the cell of two variables, or another character's |
| `WgEventComment`, `WgEventBlockEnd` | nothing |
| `WgEventRaw` | a command with no class yet: its code and parameters, logged once |

The events' `message_style` is the frame the lists' messages show in until
changed, over the player's (`WgDialogueService.style`): a game's lasting
frame (Studio's `$game_system.windowskin_name`). A message without its
frame stays bare, a message's own options win, and a new game starts
without it. The save keeps it with the text options' place and frame (the
`messages` part, after `lists`: a game loaded shows its messages where and
as they were), as the reference's system keeps its text options and skin.

The events' `message_font` is, the same way, the font the lists' messages
are written in until changed (the message's `font`, a variation
`MessageText_<font>` of the box's Theme): Studio's `apply_message_font(5)`.
A message's own options win; a new game or a loaded one starts without it:
not saved, as the reference's window does not keep its font.

Characters are named as RPG Maker does: -1 the player, 0 the event running
the list, a number an event of its map.

**Messages.** One at a time: while another list's message or question is
under way, a list's own waits its turn (it is not queued, so a list dropped
meanwhile shows nothing). `[look_to=3]` in a message turns the player toward
event 3 of the list's map (0: nothing).

## Conditions

`WgEventIf` holds one condition (see *Commands*), its opposite with
`negate`, or several: `ALL` (each of `terms`) and `ANY` (one of them). A part
the engine cannot read yet is false, whatever wraps it.

**Seeing the player**, as RPG Maker's trainers do (the character `number`,
0 the event running the list):

- `PLAYER_SEEN`: the player stands within `reach` cells ahead of it (its
  own cell counted), on its level, and the first cell it could not step
  from, going ahead, is next to the player's (nothing between them);
  `reaches` gives one reach per facing (down, left, right, up) instead. With
  `side`, a band `side` cells wide on each side: the player seen in it, the
  way blocked somewhere (or the watcher `through`), as RPG Maker's. A
  watcher `through` never sees along a line. The action key, pressed facing
  it, is seen too. `then_common`: a common event started once it is seen.
- `PLAYER_IN_LINE`: the player on the line `direction` from it, at most
  `reach` cells, whatever stands between.
- `PLAYER_IN_RECT`: at most `size.x` cells across and `size.y` along.
- `PLAYER_IN_CIRCLE`: its distance squared at most `value`.
- `SCRIPT`: a GDScript expression in the project's script words (feature
  22).

Also: `LOCAL_SWITCH` of event `event` of `map` (empty: the map the list
started on), and `CELL`: character `number`'s cell, counted from its map's
origin, along `axis` (0: x, 1: y), compared to `value`.

Not yet: the reference's switch turning every detection off, its Safari
mode, and a spotted player made to walk.

## Common events

`WgCommonEvent` resources, `res://common_events/<number>.tres` (paths
`common_events`): a list called by number, or run by itself (`AUTORUN`,
`PARALLEL`) while its `switch` (a flag) is on. Calls nest up to 100 deep; a
missing one is logged once.

## The screen and the sound (step 2)

What a scene does to the screen and the sound around its messages and
moves, as the reference does, in RPG Maker's ticks (60 a second; a
command's `n` frames last `n / 30` s, as `WgEventWait`'s).

**`Wildgrass.screen`**, a service the commands and a game's own code use,
kept by the save (part `screen`, after `map`), as the reference keeps its
screen:

| Effect | As the reference | Drawn |
|---|---|---|
| **Tone** `tone(Vector4(red, green, blue, gray), seconds)`, each -255 to 255 (gray 0 to 255) | each tick a share of the way left (`(now × (d - 1) + target) / d`) | the map and its characters, under the pictures and the screens: red, green, blue added, gray the colours toward grey |
| **Neutral tone** `tone(Vector4.ZERO, seconds)` | the reference goes back to its day and night tone | back to the day's tint or tone (feature 16): while a tone is set, the day's is not applied; it fades back in as the tone fades out |
| **Flash** `flash(Color, seconds)` | its alpha down to 0 | over the map and the pictures |
| **Shake** `shake(power, speed, seconds)`, 1 to 9 | RPG Maker's sideways swing, back to 0 at the end | the map and its characters move sideways; the pictures and the screens stay |
| **Scroll** `scroll(direction, cells, speed)`, speed 1 to 6 (`2^speed / 128` cells a tick) | `start_scroll`: the view slides away from the player and stays there until a scroll brings it back; held within the map as the camera is | the camera's offset; `is_scrolling()` |
| **Pictures** 1 to 50: `show_picture(n, texture, options)`, `move_picture(n, seconds, options)`, `rotate_picture(n, speed)`, `tone_picture(n, tone, seconds)`, `erase_picture(n)`; options: `origin` (top-left or centre), `position`, `zoom` (%), `opacity` (0 to 255), `blend` (normal, add, subtract) | `Game_Picture`: moving a share of the way each tick; rotating `speed / 2` degrees a tick | above the map, under the messages and screens, in game pixels from the screen's top-left; number `n` over `n - 1`; not toned by the screen's tone |
| **Freeze** `freeze()`, then `transition(texture, seconds)` | `Graphics.freeze` and `transition`: what shows stays still until the transition, 10 ticks at most (then it comes back by itself through 8 ticks of dissolve: a door that freezes then moves the player shows the new map); a transition takes 20 ticks of dissolve, or 60 through a transition picture (its dark parts first) | a still of the screen, at the screen's size, over everything but the screens |

Weather (`236`) is feature 17's: `Wildgrass.weather.current`, `none`,
`rain`, `storm` or `snow` by RPG Maker's number (the reference turns storm
into rain), its power and fade kept as the weather's.

**Sound**: the audio service (feature 15) gains `fade_music(seconds)`,
`fade_ambience(seconds)`, `stop_effects()`, `memorize()` and `restore()`
(the music and ambience playing, and back). A jingle (RPG Maker's ME)
pauses the music as the engine's jingles do; the list does not wait for it.

**Commands**, each a resource a game edits in the inspector:

| Command | Does |
|---|---|
| `WgEventScreenTone` | `tone` (a `Vector4`), `seconds`; the list goes on |
| `WgEventScreenFlash` | `color`, `seconds`; the list goes on |
| `WgEventScreenShake` | `power`, `speed`, `seconds`; the list goes on |
| `WgEventScrollMap` | `direction`, `cells`, `speed`; waits for a scroll under way first, then goes on |
| `WgEventPicture` | `action` (`SHOW`, `MOVE`, `ROTATE`, `TONE`, `ERASE`), `number`, `texture`, `origin`, `position` (or two variables), `zoom`, `opacity`, `blend`, `seconds`, `speed`, `tone`; the list goes on |
| `WgEventFreezeScreen`, `WgEventScreenTransition` | the screen held still (after a message under way); then shown again, `texture` (none: a dissolve) over `seconds`; the list waits until the transition ends, as RPG Maker's game does |
| `WgEventWeather` | `weather`, `power`, `seconds` |
| `WgEventSound` | `kind` (`MUSIC`, `AMBIENCE`, `JINGLE`, `EFFECT`), `sound`, `volume`, `pitch` |
| `WgEventFadeSound` | `kind` (`MUSIC`, `AMBIENCE`), `seconds` (0: at once) |
| `WgEventStopEffects`, `WgEventMemorizeSound`, `WgEventRestoreSound` | as their names |

**The Studio importer** writes them from codes 203, 221 to 225, 231 to
236, 241 to 251 (a tone, a colour: four numbers each, as Studio keeps
them; an `RPG::AudioFile`: its name, volume and pitch), and copies the
pictures, transition pictures, music, jingles and effects the events name
into the game (`graphics/pictures/`, `graphics/transitions/`, `audio/…`),
as it does sheets and sounds already. A sound with no file Godot plays
stays raw, counted by what it lacks; a GIF picture plays (step 4).

## Scripts compiled ahead

Compiling a script takes some milliseconds: a list running several at
its first run held its frame (a third of a second at the tower's
welcome). As a map is built, its events' scripts (lists, conditions,
routes' steps) are queued and compiled all together: each its own class
inside one, so the project's script context, which every compile reads
whole, is read once (89 scripts of a map in about 17 ms, the time of one
alone). A warp's or a reload's are compiled when the screen is covered
(`WgMapsService.covered`; with no transition, in the frame of the cut),
nothing while the fade going out plays: no frame the player sees holds
them. A neighbour's are compiled on the frame after it is built. One
needed before is compiled then. A script holding a string over several
lines is compiled alone (the inner class would indent it). If one does
not compile, the rest are compiled by halves, a half each frame, down to
the broken one alone, which is told with its place when it runs, once.

A game loaded stops every list and every route a list imposed; the
events' own ways of moving stay (they had been wiped: nobody walked after
a load).

## Animated pictures (step 4)

Studio shows a GIF as a picture: a picture command names `Starter
selection open`, Studio finds `starter selection open.gif`, before any
PNG and whatever its case, and plays it. The sample has eight, all on its
introduction's map (`map013`):

| Scene | GIFs | Played |
|---|---|---|
| The starter choice | six of the whole screen (320×240): `open`, `wiggle`, `left`, `right`, `zoom`, `unzoom`; 7 to 37 frames of 2 or 3 hundredths, the last of 30 | one after another on picture 2, over a PNG on picture 1; each waited for by a loop on the script condition `$scene.spriteset.sprite_picture(2).gif_done?`, then erased; looping turned off once, before the first (`….gif_loop_disabled = true`), on again at the end |
| The professor's welcome | `Ball-open-fx`, the whole screen, 11 frames of 3 hundredths, no loop block | at 50 %, added, looping until erased, about a second later |
| The player's look | `CursorGif`, 32×36, 2 frames of 30 hundredths | looping while the player chooses |

Today they show nothing, and the scripts waiting for them are still to
write: the starter choice's first loop never ends.

### What the reference does

- **Fifty sprites**, one per picture number, made with the map's view and
  kept. A sprite reads its picture again only when the picture's name
  changes: a GIF is found first (`name.gif`), its whole file read from disk
  (no cache: read again at each show), a texture of its size made, and a
  native reader keeps the file's bytes and one buffer of its size, into
  which it decodes the frame due, sent to the texture.
- **Its clock**, moved by the sprite once a map frame (60 a second), after
  the events have run: the first frame is drawn at once; then a frame is
  left once its delay (hundredths × 10 ms) is reached by the time counted,
  16.67 ms a tick, the rest kept; one frame a tick at most; after the last,
  the first. It always loops, whatever the file's loop count. A frame with
  no delay given lasts 1 s; a delay of 0, one tick.
- `gif_done?`: true on the last frame, and true for a sprite with no GIF.
- `gif_loop_disabled = true`: once on its last frame, the clock stops
  there. The flag is the sprite's: it stays as other pictures are shown on
  that number, is not saved, and is lost when the map's view is made again.
- `sprite_picture(n).update`: the sprite reads its new name at once and
  moves its clock one tick. The sample calls it right after each show, so
  that its loop sees the new GIF rather than none; the GIF then counts two
  ticks in that frame.
- A list waiting on `gif_done?` sees the last frame one frame after it is
  drawn, at its next check: in the sample, the last frame (30 hundredths)
  shows 1 to 3 ticks, then is erased.

### Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| A GIF shown again under the same name, with no frame of the map between (erased and shown at once, or shown over itself), goes on where it was. | Each show starts it from its first frame. |
| `gif_done?` is true while the sprite has not read the new name yet: a loop that does not call `update` first ends at once. | The state is the screen's: a picture shown is known at once. |
| The loop flag lives on the sprite: not saved, lost when the map's view is made again. | Kept per number by the screen, through erase and show as the reference, saved, back to looping in a new game. |
| A save keeps the picture's name only: loaded, the GIF starts again from its first frame. | Saved with its frame and the time counted in it. |
| The file is read from disk at each show; one GIF replacing another leaves the old texture to the garbage collector. | Read once with the map (see below); one texture per animated picture shown, freed when it is erased. |
| A PNG shown on a number that showed a GIF, with no erase between, keeps the GIF's reader: the GIF's frames go on being drawn into it. | What is shown replaces all, its animation too. |
| A frame that asks its part cleared, with no clear colour, fills it with the low byte of the background colour repeated. | The background colour of its table. |
| A frame that asks the picture put back draws the last frame kept over what shows, not over what showed before it. | What showed before it, kept and put back. |

What Studio shows stays exact: the clock, the loop, `gif_done?` on the
last frame's first tick, the extra tick of `update`.

### What we do

**The engine's**, for any game:

| Word | Does |
|---|---|
| `WgAnimatedPicture` (a resource) | `size`; its frames: for each, the part that changed since the frame before (a rectangle and its pixels, lossless; its unchanged pixels left clear when the changed ones are opaque, laid over the frame before), the first whole; and how long each shows (`seconds`) |
| `WgEventPicture.picture` | what a picture shows: a `Texture2D` or a `WgAnimatedPicture`, one field for both |
| `Wildgrass.screen.show_picture(number, picture, options)` | `picture` a `Texture2D` or a `WgAnimatedPicture`, played from its first frame |
| `Wildgrass.screen.picture_done(number)` | true on its animation's last frame; true for a still picture or none, as the reference |
| `Wildgrass.screen.set_picture_looping(number, looping)` | false: once on its last frame, it stays there; kept for that number until changed |
| `Wildgrass.screen.step_picture(number)` | its clock moved one tick at once |

The clock is the reference's, counted in the screen's ticks: it runs
headless, follows the game's speed (feature 20), stops when the game
pauses, and is saved. A picture moved, turned, toned keeps playing;
erased, its animation goes.

**Drawn**: the screen's view keeps one texture per animated picture
shown, of its size, and an image of the frame shown. At a frame change it
decodes the frame's part and lays it on that image, then sends it to the
texture: what the reference does, with the changed part only. Back to the
first frame, the first is whole. A game loaded at frame `n` lays the
frames from the first to `n` once.

**A GIF in a game**: the engine imports `.gif` files as `WgAnimatedPicture`
(an import plugin, decoding each frame whole by its disposal, its palette
and transparency, then keeping the changed part), so any Godot game drops
a GIF in and shows it.

**Studio's**:

| Studio | Words |
|---|---|
| a picture command naming a GIF | the importer copies `name.gif`, found before a PNG and in any case, into `graphics/pictures/`; the command shows it (its `picture`) |
| `$scene.spriteset.sprite_picture(n).gif_done?` | `scene.spriteset.sprite_picture(n).gif_done()`: `picture_done(n)` |
| `….gif_loop_disabled = b` | `….gif_loop_disabled = b`: `set_picture_looping(n, not b)` |
| `….update` | `….update()`: `step_picture(n)` |
| `$scene.message_window.windowskin_overwrite = 'm_18'` | `scene.message_window.windowskin_overwrite = "m_18"`: the next message's frame (`next_message()`'s `style`) |
| `….nameskin_overwrite = 'm_2'` | `….nameskin_overwrite = "m_2"`: its speaker's window (`speaker_style`) |
| `….auto_skip = true` | `….auto_skip = true`: it goes on once written (`skip`) |
| `….position_overwrite = :top` | `….position_overwrite = &"top"`: its place (`place`); `:left` at the bottom, `:right` and `[x, y]` said, not followed |
| `$game_system.windowskin_name = 'm_22'` / `= nil` | `game_system.windowskin_name = "m_22"` / `= null`: the lists' messages' frame until changed (`message_style`), the player's back |
| `apply_message_font(5)` / `reset_message_font` | `apply_message_font(5)` / `reset_message_font()`: the lists' messages in Studio's font 5 until reset (`message_font`); also `scene.message_window.apply_font(5)` / `.reset_font()` |

### Loading, memory, cost

Measured on the sample's GIFs (Godot 4.7, headless), a frame being
320×240×4 = 300 KB. Godot reads no GIF: a game's GIF is decoded once, at
import: 150 to 560 ms a GIF, once. The parts are kept as lossless WebP,
their unchanged pixels clear: 180 KB for `left`, 528 for `open`, 54 for
`wiggle`, about 1.1 MB for the eight, against 2.1 MB of GIF files. Each
frame drawn is the same, pixel for pixel, as another GIF reader's.

| | The reference | Every frame in a texture | Changed parts, one texture (ours) |
|---|---|---|---|
| Read | the whole file at each show (60 to 600 KB; nine shows in the starter choice) | with the map: 147 frames decoded, about 85 ms added to its load | with the map: 1.1 MB of bytes, nothing decoded |
| Held while the map is only kept (the 12 maps kept, a warp's destination prepared) | nothing | 45 MB of video memory | 1.1 MB |
| Held while one plays | its file, one buffer, one texture: 1.2 MB at most | 2 to 11 MB of video memory for that one (45 MB for the eight) | the map's 1.1 MB, one image and one texture: 0.6 MB |
| At show | the file read and its header parsed | nothing | the first frame decoded: 1 ms at most |
| A frame change | a frame decoded natively, 300 KB sent | nothing | a part decoded and laid on the image (0.1 to 0.7 ms, 1 ms at worst), 300 KB sent |

A frame change decodes one part at most, as the reference's clock moves
one frame a tick at most. Sending to the video card is not measured
headless; 300 KB is a fraction of a millisecond. A game loaded at frame
`n` decodes `n` parts once: 15 ms at most (`open`, 20 frames).

## Script calls

Studio's events call Ruby methods (`give_item`, `animate_from_charset`, a
follower hidden…). The engine has a command per behaviour, `WgCall`: a
name and its arguments, run by a handler the engine registers
(`Wildgrass.events.add_call(name, callable)`); a game adds its own. The
importer turns a script line that is a call into it; a line that is more
(a loop, a block, an assignment) is reported, its behaviour to be given a
command of its own. The import report lists every call the engine does not
handle yet, with its count: it is the list of what to add.

## The Studio importer

Each event of a map, written as a `WgEvent` in its scene: every page, its
condition, look, trigger, moves and commands, translated one to one; common
events into resources (feature 10 quater, done for what the engine runs; the
rest kept raw). Messages become text keys (feature 5), the words of
Studio's dialog files written into the game's translations. Switches and
variables are named `switch_N`, `variable_N` (feature 7).

## In steps

1. Events, pages, conditions, triggers; flow, story, message and moving
   commands; move routes; common events. The importer writes events and
   their texts. On the sample: talking characters, signs, doors (with their
   animation, arrival and return points), scenes made of messages and moves.
2. Screen and sound commands, pictures.
3. Script calls, by count in the report: the sheet animations, followers,
   items given and found first; each feature's calls with the feature
   (battles, shops, the PC…).
4. Animated pictures: `WgAnimatedPicture`, the screen's clock and view,
   the GIF import; then Studio's GIFs and words. No new setting; Mirage
   shows no pictures. Checked on the sample: each GIF's frames and
   delays against the file read apart (a judge), and the three scenes
   played: each starter animation to its end then the next, the choice
   made; the welcome's ball looping until erased; the cursor looping.

Each step is checked on the sample project against Studio's own data and,
headless, by playing its events.

## Tests

Maps, events and common events are built by the tests. Covered: the last
page that holds, chosen again as the story changes, no page; blocking; the
action key, across the event or under the player, on a touch event faced
that blocks, not one stepped on nor under the player, nor a parallel one,
past a counter unless one is on it; none on another level, by the action
key or touch; touch stepped on and bumped into; a moving event found on the cell its step goes to (walking
away: not talked to, under the player either; walking in: talked to,
bumped into), none in the air; the event facing the player then turning
back, the player held, once its step ends when started mid-step, only once;
autorun again until its page changes; parallel lists beside, again, and
dropped with their page; a list going on after its page changes and after a
warp frees its map; branches and else, variables compared to variables;
loops, nested, a break leaving only its own, labels; a loop never waiting
giving the frame back; each variable operation, floored, bounded; local
switches, erasing; common events called, missing, running by themselves; a
command with no class. Moving: a route imposed, then let go; a list waiting
for it; a blocked step tried again or skipped; RPG Maker's ticks at 60 and
120 frames a second; a page route repeated or run once; moving by itself at
its frequency, still while its list runs, from a map just built; a page
route that only turns, standing its frequency between turns; the movers
of walkers freed dropped; speed, switches, through, fixed direction, on top,
opacity and graphic changed by a route; a jump's ticks; a route imposed on
the player while a list holds it; a new page ending a route; an
`EVENT_TOUCH` event walking into the player. Transfers: on the map shown
(its events kept, the player held again), to another map (the list going
on, its event forgotten, a local switch named by number still the starting
map's), by variables through the map numbers, to no map; waiting for a
warp; RPG Maker's 20 ticks of dissolve, and none without a renderer;
arriving starting no `TOUCH` page but an `EVENT_TOUCH` one; the maps
transferred to read ahead, not by variables; events placed by
cell, by variables, swapped, turned; local switches of another event and
of another map, shown there. Conditions: the player seen ahead within the
reach, not beyond, not aside, not past someone or a wall, not by a watcher
through; the reach of each facing; a band, its common event started; the
action key facing the watcher; a line, a rectangle, a circle; all, any,
turned over, a part not read making all false; a cell; another event's
local switch.
