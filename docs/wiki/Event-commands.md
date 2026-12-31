This page covers every command an event's list can hold: what each one does, its fields, and how blocks (branches, choices, loops) are laid out.

> **Example:** a fisherman's event asks "Want a rod?"; on Yes it sets switch 12, gives money and plays a sound; on No it says "Suit yourself." — a `WgEventSay`, a `WgEventChoices` and two `WgEventWhen` blocks.

## Principle

A list is the `commands` array of a `WgEventPage` or a `WgCommonEvent`: `WgEventCommand` resources run in order by `Wildgrass.events` (see [Add an event](Add-an-event)).

- **Blocks are indents.** Every command has an `indent` (0 by default). A block (a branch, an answer, a loop's body) is the commands after its start with a greater `indent`; the next command at the start's own indent ends it.
- **Characters are numbers**: `-1` the player, `0` the event running the list, any other number the event with that `event_id` on the same map. A common event called by `WgEventCallCommon` runs for its caller's event; one started by itself or by `start_common()` has none, and names events of the map shown.
- **Switches and variables are story flags and values**: switch 12 is the flag `switch_12`, variable 3 the value `variable_3` (see [Set story flags](Set-story-flags)).
- **Cells are the map's own**, counted from its top-left corner.
- A message, a choice or a number waits while any other list's message is on screen.
- At most 100 commands run in one frame: a loop that never waits gives the frame back.

## Where things go

| What | Where | Format |
|---|---|---|
| A list | `commands` of a `WgEventPage` or a `WgCommonEvent` | an array of `WgEventCommand` resources |
| A route a command imposes | `WgEventMoveRoute.route` | `WgMoveRoute` (see [Make an NPC move](Make-an-NPC-move)) |
| A common event a command calls | `res://common_events/<number>.tres` | `WgCommonEvent` |

## Steps

1. Select the event, open its page in the Inspector, and unfold `commands`.
2. Click *Add Element*, then in the new slot choose *New WgEventSay* (or any class below). Set its fields.
3. For a block, add its start (`WgEventIf`), the commands inside with `indent` 1, then the command that ends it at `indent` 0 (`WgEventElse`, `WgEventBlockEnd`).
4. Play the map and trigger the event.

## Blocks

A branch, with an else:

| # | Command | `indent` |
|---|---|---|
| 0 | `WgEventIf` (`kind` `SWITCH`, `number` 12) | 0 |
| 1 | `WgEventSay` "You have the rod." | 1 |
| 2 | `WgEventElse` | 0 |
| 3 | `WgEventSay` "Want a rod?" | 1 |
| 4 | `WgEventBlockEnd` | 0 |

A choice: the `WgEventSay` right before it is its question; each answer is a `WgEventWhen` at the choice's indent, its commands one deeper.

| # | Command | `indent` |
|---|---|---|
| 0 | `WgEventSay` "Want a rod?" | 0 |
| 1 | `WgEventChoices` (`choices` `["Yes", "No"]`, `cancel` 2) | 0 |
| 2 | `WgEventWhen` (`choice` 0) | 0 |
| 3 | `WgEventSetSwitches` (12 on) | 1 |
| 4 | `WgEventWhen` (`choice` 1) | 0 |
| 5 | `WgEventSay` "Suit yourself." | 1 |
| 6 | `WgEventBlockEnd` | 0 |

A loop: `WgEventLoop` at indent 0, its body at 1, `WgEventRepeat` at 0. A `WgEventBreak` inside leaves it.

## Flow

| Command | Fields | Does |
|---|---|---|
| `WgEventIf` | `kind`, see [Conditions](#conditions); `negate` | runs its block when the condition holds (turned over by `negate`) |
| `WgEventElse` | | runs its block when the `WgEventIf` before it at its indent did not hold |
| `WgEventBlockEnd` | | marks the end of a block; does nothing |
| `WgEventLoop` | | starts a loop: its body runs up to the `WgEventRepeat` at its indent |
| `WgEventRepeat` | | goes back to the start of the loop at its indent |
| `WgEventBreak` | | leaves the loop it is in |
| `WgEventLabel` | `label` | a place to jump to |
| `WgEventJump` | `label` | goes on from the first `WgEventLabel` of that name; none: goes on |
| `WgEventExit` | | ends the list |
| `WgEventReturnToTitle` | | ends the list, then the game goes back to its title (`Wildgrass.title.back()`) |
| `WgEventErase` | | removes the running event until its map is built again; ends the frame |
| `WgEventCallCommon` | `common_event` (a number) | runs that common event's list, then goes on (see [Add a common event](Add-a-common-event)) |
| `WgEventWait` | `seconds` (0) | waits; the player stays held |
| `WgEventScript` | `source` | runs GDScript lines; the list waits until they end (see [Write an event script](Write-an-event-script)) |
| `WgEventComment` | `text` | a note; does nothing |
| `WgEventRaw` | `code`, `parameters`, `about` | a command the engine has no class for: does what your game gave for its `code` ([below](#a-command-an-import-kept)), else logs "not handled yet" once and goes on |

## Conditions

`WgEventIf.kind`, and the fields each kind reads:

| `kind` | Fields | Holds when |
|---|---|---|
| `SWITCH` | `number`, `on` | switch `number` is on (`on`) or off |
| `VARIABLE` | `number`, `comparison`, `value`, `against_variable` | variable `number` compares to `value`, or to variable `value` when `against_variable` |
| `LOCAL_SWITCH` | `letter`, `on`, `event`, `map` | local switch `letter` of the running event, or of event `event` of map `map` (empty: the map the list started on), is on (`on`) or off |
| `TIMER` | `on`, `value` | the timer is on and shows at least (`on`) or at most `value` seconds; stopped or never started: never (see [The timer](#the-timer)) |
| `FACING` | `number`, `direction` | character `number` faces `direction` |
| `MONEY` | `on`, `value` | the money is at least (`on`) or at most `value` |
| `ITEM` | `item` | the bag holds the item |
| `KEY` | `action` | the input action is held |
| `STORY` | `condition` | a story condition holds (`bell_told, !bell_hung`) |
| `PLAYER_SEEN` | `number`, `reach`, `reaches`, `side`, `able_to_fight`, `then_common` | character `number` (0: this event; 1 by default) sees the player within `reach` cells ahead and aside, nothing between them (`reaches`: one reach per facing, down, left, right, up; `side`: a band that wide on each side, the way across to the player's line clear too). Walls and characters stop the sight, the character going through them or not. `able_to_fight`: only a player with a Pokémon able to fight (a trainer's sight). Then common event `then_common` starts, if not 0 |
| `PLAYER_IN_LINE` | `number`, `reach`, `direction` | the player is on the line `direction` from character `number`, at most `reach` cells, whatever stands between |
| `PLAYER_IN_RECT` | `number`, `size` | the player is at most `size.x` cells across and `size.y` along from character `number` |
| `PLAYER_IN_CIRCLE` | `number`, `value` | the player's distance to character `number`, squared, is at most `value` |
| `CELL` | `number`, `axis`, `comparison`, `value` | character `number`'s cell on the map, x (`axis` 0) or y (1), compares to `value` |
| `ALL` / `ANY` | `terms` | each / one of `terms` (other `WgEventIf`) holds |
| `SCRIPT` | `source` | a GDScript expression in the script words is `true` |
| `POKEMON` | `number`, `check`, `what` | the party's Pokémon at `number` (0 the first) passes `check`: `ALIVE` (HP left, no egg), `NAMED` (the name it shows is `what`), `KNOWS` (the move `what`; an egg none), `HOLDS` (the item `what`), `ABILITY`, `STATUS` (`what` empty: none); no Pokémon there: never |
| `BATTLE_RESULT` | `results` | the last battle this list started ended with one of `results` (`won`, `lost`, `fled`, `caught`, `blown_away`, `foe_fled`); none played: never. Put it after a `WgEventTrainerBattle` or `WgEventWildBattle` to branch on how it ended |
| `UNSUPPORTED` | `about` | never: logs "not handled yet" once; makes a whole `ALL` or `ANY` false |

`comparison`: `EQUAL`, `AT_LEAST`, `AT_MOST`, `MORE`, `LESS`, `NOT_EQUAL`. Defaults: `number` 1, `on` true, `letter` `A`, `reach` 1, `direction` down.

## Messages

| Command | Fields | Does |
|---|---|---|
| `WgEventSay` | `text` (a text or a translation key) | shows a message; the list waits until it is read. Right before a `WgEventChoices` or a `WgEventInputNumber`, it is their question |
| `WgEventChoices` | `choices`, `cancel` (0) | asks; the `WgEventWhen` of the answer runs. `cancel`: 0 the cancel key does nothing, `n` it answers `n - 1` (a choice, or `4`: the `WgEventWhenCancel` block) |
| `WgEventWhen` | `choice` | its block runs when the choice before it at its indent took `choice` (from 0) |
| `WgEventWhenCancel` | | its block runs when the choice was cancelled into its own answer (`cancel` 5) |
| `WgEventInputNumber` | `variable` (1), `digits` (1, up to 9) | asks a number from 0 into the variable; the cancel key does nothing |
| `WgEventTextOptions` | `place` (`TOP`, `MIDDLE`, `BOTTOM`), `frame` (true) | where the next messages of every list show, and whether with their frame (without: the style `transparent`) |
| `WgEventMessageStyle` | `style` | the frame of every message of the lists from now on, until changed; empty gives the player's frame back (see [Show a message](Show-a-message)) |
| `WgEventMessageWindow` | `style`, `speaker_style`, `skip` | the next message alone: its frame, its speaker's frame, and whether it goes on by itself once written (see [Show a message](Show-a-message)) |
| `WgEventNameInput` | `letters` (8), `value`, `first`, `sheet` | opens the `naming` screen on the player's name; the name confirmed is the trainer's (see [Set up the introduction](Set-up-the-introduction)). With `value`, someone else's name, a rival's: kept in that story value, starting with it (`first` while unset), `sheet` beside it; a text writes it with `{value:rival}` |
| `WgEventShop` | `goods` (item ids), `prices` (item id → price), `currency` (empty: money) | opens the shop; the list waits until it closes (see [Open a shop](Open-a-shop)) |
| `WgEventSafari` | `action` (`ENTER`, `LEAVE`), `balls` (-1: the config's), `steps` (-1: the config's; 0: no limit) | begins a visit to a Safari Zone, or ends the one under way; the list goes on at once (see [Set up a Safari Zone](Set-up-a-Safari-Zone)) |
| `WgEventBoxes` | | turns the PC on: its box screen (`boxes`), or what the player picks when it asks; the list waits until they leave it (see [Use the PC](Use-the-PC)) |
| `WgEventMysteryGift` | | opens the mystery gifts' menu (`mystery_gift`); the list waits until the player leaves it (see [Give mystery gifts](Give-mystery-gifts)) |
| `WgEventVideo` | `video` (a `VideoStream`), `skip_after` (-1: never), `pixelated` (false) | plays a video (`video` screen); the list waits until it ends or is skipped (see [Play a video](Play-a-video)) |
| `WgEventRide` | `mode` (`surf`, `land`, `bike`, `acro_bike`, empty) | changes the player's ride: onto the water, ashore, on a bike, off it (see [Surf and ride a bike](Surf-and-ride-a-bike)) |
| `WgEventFieldMove` | `index` (0), `index_value` (empty) | shows the `field_move` screen, a party Pokémon crossing a band with its cry: the one at `index`, or at the index the story value `index_value` holds (`party_chosen`, set as a move is used from the party); the list waits until it closes. None there: logged, the list goes on (see [Surf and ride a bike](Surf-and-ride-a-bike)) |

A message may turn the player toward an event of the list's map: `[look_to=3]`.

## Story and money

| Command | Fields | Does |
|---|---|---|
| `WgEventSetSwitches` | `first`, `last` (1), `on` | switches `first` to `last` on or off |
| `WgEventSetLocalSwitch` | `letter` (`A` to `D`), `on`, `event`, `map` | a local switch of the running event, or of event `event` of map `map` (empty: the map the list started on) |
| `WgEventSetVariables` | `first`, `last`, `operation`, `operand`, `value`, `value_max`, `item`, `character_value`, `game_value`, `pokemon_value`, `about` | variables `first` to `last`, by an operation on an operand; whole numbers, between -99 999 999 and 99 999 999, division floored |
| `WgEventChangeMoney` | `amount`, `by_variable`, `variable`, `take` | gives money, or takes it (`take`): `amount`, or variable `variable` when `by_variable`; never below 0 nor above the bag's most |
| `WgEventTimer` | `start` (true), `seconds` (0) | starts the timer on `seconds`, or stops it (`start` false), its seconds kept (see [The timer](#the-timer)) |
| `WgEventChangeItems` | `item`, `amount` (1), `by_variable`, `variable`, `take` | gives `item`, or takes it (`take`): `amount`, or variable `variable` when `by_variable`; below 0 goes the other way. Given all or nothing, with the bag's jingle; taken, all held at most (see [Give or take an item](Give-or-take-an-item)) |
| `WgEventEncounters` | `allowed` (true) | forbids wild encounters (`allowed` false) or allows them again; saved (see [Add wild Pokémon](Add-wild-Pokemon)) |
| `WgEventButtonInput` | `variable` (1), `buttons` | waits until an action of `buttons` is pressed and sets variable `variable` to its number; default: the arrows 2, 4, 6, 8, `ui_cancel` 12, `ui_accept` 13. A key held as the list starts is not taken; of two pressed at once, the later in `buttons` wins; an action the project has not is logged |
| `WgEventOpenMenu` | | opens the pause menu, even while it is shut; the list waits until it closes. Over a screen already open: nothing, the list goes on |
| `WgEventOpenSave` | | opens the save screen, even while saving is shut; the list waits until it closes |

`WgEventSetVariables`:

| Field | Values |
|---|---|
| `operation` | `SET`, `ADD`, `SUBTRACT`, `MULTIPLY`, `DIVIDE`, `MODULO` |
| `operand` | `CONSTANT` (`value`), `VARIABLE` (variable `value`), `RANDOM` (from `value` to `value_max`), `ITEM` (the count of `item` in the bag), `CHARACTER` (of character `value`: `character_value`), `GAME` (`game_value`), `POKEMON` (of the party's Pokémon at `value`, 0 the first: `pokemon_value`; none there: 0), `UNSUPPORTED` (0, logged) |
| `character_value` | `X`, `Y` (its cell on the map), `FACING` (2 down, 4 left, 6 right, 8 up), `SCREEN_X`, `SCREEN_Y`, `TERRAIN_TAG` (the tile data `terrain_tag`) |
| `game_value` | `MAP_ID` (the last three digits of the map's id: `map019` gives 19), `MONEY`, `PLAY_TIME` (seconds), `TIMER` (the timer's seconds, kept once stopped; 0 if never started), `PARTY_SIZE` (eggs too), `STEPS` (the steps the field steps count), `SAVE_COUNT` (the game's writes, `Wildgrass.save.writes`) |
| `pokemon_value` | `LEVEL`, `EXPERIENCE`, `HP`, `MAX_HP`, `FRIENDSHIP`, `ATTACK`, `DEFENSE`, `SPEED`, `SPECIAL_ATTACK`, `SPECIAL_DEFENSE` |

### The timer

RPG Maker's timer, one for the whole game (`Wildgrass.events.values`). Started by a `WgEventTimer`, it counts down while the map plays: not under a battle, nor under a screen that stills the map (the menu, the bag). At 0 it stays on, showing `00:00`, until stopped: nothing else happens, so a parallel event checks it with a `TIMER` condition and does what the game wants. The save keeps it, on or stopped, with its seconds.

While it is on, its minutes and seconds (`MM:SS`) show at the top right, under every screen: the screen `timer`, a `WgTimerDisplay`, made the first time the timer starts. It is not a screen of the stack: it takes no key and stops no one. For your own, inherit `res://addons/wildgrass/events/timer_display.tscn`, change its look (its `Time` label, or any node: override `show_seconds()`), and point the setting *wildgrass/screens/timer* to it (see [Replace a screen](Replace-a-screen)).

From code:

```gdscript
var values := Wildgrass.events.values
values.start_timer(90)        # 01:30, counting down on the map
values.is_timer_on()          # true
values.timer_seconds()        # whole seconds left, rounded down
values.stop_timer()           # hidden, its seconds kept
```

## Moving

| Command | Fields | Does |
|---|---|---|
| `WgEventTransfer` | `map`, `cell`, `by_variables`, `map_variable`, `x_variable`, `y_variable`, `direction`, `transition`, `level` | takes the player to `cell` of `map` (empty: the map shown), or to the map numbered by variable `map_variable` (the map config's `numbers`) at the cell of two variables; faces `direction` (zero: as it was); `transition` `dissolve` (default, a third of a second) or `none`; stands on `level` (`0` the ground, `1` a bridge's deck; `-1`, the default: as it was where a deck of that level is, else the ground). Waits for a message or a warp under way; the list goes on once the player has arrived, on the new map too |
| `WgEventSetEventLocation` | `character`, `mode`, `cell`, `x_variable`, `y_variable`, `other`, `direction` | puts a character at once on `cell` (`mode` `CELL`), on the cell of two variables (`VARIABLES`), or swaps it with character `other` (`SWAP`); then faces `direction` (zero: as it was) |
| `WgEventMoveRoute` | `character` (0), `route` | the character follows `route` now; its own moves wait until it ends. The list goes on |
| `WgEventWaitForMoves` | `character` (-2) | waits until the routes and paths imposed have ended: every one (-2), or one character's |
| `WgEventScrollMap` | `direction`, `cells` (1), `speed` (1 to 6, 4) | slides the view, held within the map; it stays there until a scroll brings it back. Waits for a scroll under way first |
| `WgEventSetTile` | `cell`, `layer`, `tile`, `kept` (on) | puts `tile` (source, atlas x and y, alternative; a source below 0 empties) on `cell` of the layer of that node name, counted from the event's map; `kept`, it stays when the map is built again and in the save ([Set up tiles](Set-up-tiles)) |
| `WgEventPlayerGraphic` | `sheet` | the player shows that character sheet (none: nothing) until a look is set (see [Change the player look](Change-the-player-look)) |
| `WgEventPlayerTransparent` | `on` (true) | the player is not drawn (`on`), still there and walking, or drawn again; saved with the player's look |

## Screen

| Command | Fields | Does |
|---|---|---|
| `WgEventScreenTone` | `tone` (red, green, blue -255 to 255, gray 0 to 255), `seconds` | tones the map; zero: back to the day's tint. The list goes on |
| `WgEventScreenFlash` | `color` (white), `seconds` | a flash over the map and the pictures, fading out. The list goes on |
| `WgEventScreenShake` | `power`, `speed` (1 to 9, 5), `seconds` | shakes the map sideways. The list goes on |
| `WgEventFreezeScreen` | | holds what shows still until a `WgEventScreenTransition` (without one, it comes back by itself after a sixth of a second); waits for a message under way first |
| `WgEventScreenTransition` | `texture`, `seconds` | shows the frozen screen again: a dissolve, or through `texture` (its dark parts first); `seconds` 0: a third of a second, one second with a texture. The list waits until it ends |
| `WgEventPicture` | `action`, `number` (1 to 50), `picture`, `origin`, `position`, `by_variables`, `x_variable`, `y_variable`, `zoom` (%), `opacity` (0 to 255), `blend`, `seconds`, `speed`, `tone` | `SHOW`, `MOVE`, `ROTATE`, `TONE`, `ERASE` picture `number` over the map (see [Show a picture](Show-a-picture)). The list goes on |
| `WgEventWeather` | `weather` (`none`), `power` (0 to 9, 5), `seconds` | sets the weather outside; `seconds` is not used yet (see [Add weather](Add-weather)) |

`origin`: `TOP_LEFT`, `CENTER`. `blend`: `NORMAL`, `ADD`, `SUBTRACT`. `position`: game pixels from the screen's top-left.

## Sound

| Command | Fields | Does |
|---|---|---|
| `WgEventSound` | `kind` (`MUSIC`, `AMBIENCE`, `JINGLE`, `EFFECT`), `sound`, `volume`, `pitch` (1.0) | plays a sound; an empty `sound` stops the music or the ambience. The list does not wait for a jingle |
| `WgEventFadeSound` | `kind` (`MUSIC`, `AMBIENCE`), `seconds` (0: at once) | fades it out |
| `WgEventMemorizeSound` / `WgEventRestoreSound` | | keeps the music and ambience playing / plays them again |
| `WgEventStopEffects` | | stops every effect playing |
| `WgEventBattleMusic` | `music`, `volume`, `pitch`, `won` | the music the next battles play (`Wildgrass.audio.battle_music`), saved; with `won`, the one once they are won (`battle_won_music`; no music: the sounds' own) |
| `WgEventBattleBackground` | `background` | the background the next battles show over the map's (`Wildgrass.battles.background`), until a warp; none: the map's again; not saved |

See [Play music and sounds](Play-music-and-sounds).

## Battles

| Command | Fields | Does |
|---|---|---|
| `WgEventWildBattle` | `can_flee` (true), `can_lose` (false) | the wild Pokémon a tool brought out (a rod, Rock Smash) comes out; nothing if none waits. A battle lost that sends the player back ends the list (see [Start a wild battle](Start-a-wild-battle)) |
| `WgEventTrainerSight` | `trainer` (an id), `music` (none), `music_volume` and `music_pitch` (1), `sound` (none), `sound_volume` and `sound_pitch` (1), `text` | the event walks up to the player who was seen: it turns to it; unless already next to it, its `sound` (else the `exclamation` sound) and emotion, 54 frames; its eye music (`music`, else the trainer's `eye_music`, else the `trainer_eye` sound) over the map's, which comes back after the battle; it walks a step at a time, the longer way first, the other when blocked, and stops where it is when both are; both face each other and `text` is said (see [Add a trainer](Add-a-trainer)) |
| `WgEventTrainerBattle` | `trainer` (an id), `can_lose` (false), `ally_can_win` (false), `music` (none), `rotation` (false: on, fought in rotation, see [Add a trainer](Add-a-trainer)), `disable` (`"A"`), `enable` (`"B"`) | the battle against that trainer; the list waits for it. Once a battle was played, the event's local switch `disable` is off and, won, `enable` is on; empty: none. Nothing changes when no battle could be played. A battle lost that sends the player back ends the list (see [Add a trainer](Add-a-trainer)). `by_variables`: its trainers are read as it runs from `trainer_variable`, `with_variable` and `ally_variable`, a value `n` naming `id_format % n` (`"%d"`); a second one or an ally of 0, none |

## A command of your own

Extend `WgEventCommand` and override `run()` (`_Run`, the list running, is a constant of `WgEventCommand`). Return `true` to go on to the next command now, `false` to stop until the next frame and run this command again.

```gdscript
class_name HealPartyCommand
extends WgEventCommand


func run(_running: _Run) -> bool:
	Wildgrass.party.heal()
	return true
```

## A command an import kept

A Studio project's command with no engine class is a `WgEventRaw`, with its code and its parameters as the project has them. Say once what that code does, and it does so in every map and every common event, with nothing to import again:

```gdscript
# An autoload, listed after Wildgrass.
extends Node


func _ready() -> void:
	Wildgrass.events.add_command(353, _game_over)


func _game_over(running: WgEventCommand._Run, _parameters: Array) -> void:
	await running.events.dialogue.say("It is all over…")
	running.story.set_flag(&"game_over")
```

- Your method gets the list running, as a command's `run()` does (`running.character(number)`, `running.event`, `running.story`), and a copy of the parameters. The list waits until it ends (`await` allowed); what it returns is ignored.
- One method for a code: the last given.
- It answers only for the commands the engine left as they are. A code the engine knows runs as always; one it could not import (a sound's file missing, a map not in the project) is left too, and comes to your method.
- A script to write is not one: write its file ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)).
- Give a method of a node that stays, as here, not a lambda that uses a service it keeps in a variable: the lambda would hold the service, and the service the lambda, past the end of the game.

## Check it

A command the engine cannot run (a `WgEventRaw` your game does nothing of, a missing common event, a condition `UNSUPPORTED`) logs one warning on the `events` channel, "not handled yet: …" (see [Read the log](Read-the-log)).

## See also

- [Add an event](Add-an-event): pages, triggers, and how lists run.
- [Write an event script](Write-an-event-script): what commands cannot say.
- [Set story flags](Set-story-flags): switches, variables, local switches and conditions.
- [Studio: import a project](Studio-Import-a-project): a Studio project's events come with these commands.
