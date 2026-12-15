# Saving: what is left

The rest is built and stated in [the spec](../spec/save.md); the original design is [archived](archive/09-save.md).

## Autosave

Status: Ludovic's decision A (2026-12-15); the points marked *proposed* are
to be agreed.

The reference has no autosave: with the game's setting off, as it is by
default, nothing changes. Studio's projects keep it off.

### What the player sees

- **The game's setting**: `autosave` in the `save` config, off by default.
- **The player's option**: when the game turns the setting on, an option
  `autosave` (On / Off) shows in the options screen, Off by default, kept
  with the other options.
  - It is listed last in the options' default `order`.
  - A game that writes its own `order` lists it there. Otherwise, with the
    setting on and the option not listed, a warning is logged at start.
- **When it saves**: after each change of map, a warp or a crossing, into
  the game's slot (`save.slot`).
  - It saves silently: no message, and not the `save` sound the player's
    own saves play.
  - It is the normal save, so the slots screen shows it with its time.

### When it does not save

- **In a battle** (`refused_now`), and while saving is off (the story flag
  `save_disabled`, Studio's command 134 and `game_system.save_disabled`).
  It logs nothing: neither case is an error.
- **On the map a game is loaded on, and on a new game's first map**: the
  map is the same as the saved one, or there is no map before it. A reload
  of the same map does not count either.
- **While an event's list runs, or a screen is open** *(proposed)*. The
  save waits until the player is free again, then writes once.
  - Why: a door is a warp inside an event's list, and a game file keeps no
    running list. Saved at the warp, a cutscene going on after it would be
    lost: the loaded game starts after the warp, the rest of the scene
    never played.
  - If the player is not yet free when the next map change comes, only one
    save is made.
  - A battle that opens first delays it: it saves after the battle.
  - If saving became off meanwhile, nothing is saved.
- **Without a slot** (`save.slot` 0): nothing. Autosave never makes a new
  file.

### How it is built

- `WgAutosave` (`save/autosave.gd`):
  - it follows the maps, the save, the events, the screens and the story;
  - it writes through `WgSaveService.write(slot)`;
  - it checks each frame only while a save waits.
- `WgSaveService.is_loading`: true while a game is restored, so that the
  load's own warp is not taken for a change.
- `WgSaveService.write(slot, quietly)`: a quiet write plays no `save`
  sound (the audio's `written` listener).
- Its cost: a save written as the player crosses a map's edge, the screen
  not covered, is measured on the Sample's game. A held frame is reported
  before it is merged.
- The option `autosave` is added by the services when the setting is on.
  Its words are `wg.options.autosave` and `wg.options.autosave_help`; the
  value words are On / Off, as the others.

### Tests

- The setting off: no option, nothing written.
- The setting on and the option on:
  - a warp writes the slot;
  - a crossing writes it too;
  - a reload, a load, or a new game's first map writes nothing.
- No write in a battle or with `save_disabled`, and nothing logged.
- A warp inside an event's list writes once the list ends.
- No `save` sound; no file without a slot.
- The option off: nothing written.
- The warning when the setting is on and the order lacks the option.

### Docs

- Spec: Save (SAV-), the options' requirements, the words' list.
- Wiki: Save the game, Add an option.
