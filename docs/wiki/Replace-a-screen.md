This page covers screens: every screen the engine opens, its default scene and class, replacing one with your own scene, and writing a new screen.

> **Example:** a game draws its pause menu on a parchment scroll: it inherits the engine's menu scene, restyles it, and points the setting *wildgrass/screens/menu* to it. It also adds a thank-you screen of its own.

## Principle

A screen is a scene whose root is a `WgScreen` (a `Control`). `Wildgrass.screens` (a `WgScreensService`) opens it by its **id**, over the map, in a layer above the game.

- **Which scene opens**, first match wins: a scene set while playing (`set_scene()`), the project setting *wildgrass/screens/&lt;id&gt;*, the engine's default.
- Screens **stack**. Only the top one gets the keys, the mouse and focus. While any screen is open, the player does not walk.
- Every screen's scene is read once as the game starts, in the background, and kept: none is read as it opens.
- The engine's scenes use Godot's default theme. Replace their look, keep what their script needs.
- A screen reads the engine's services through its `services` field (`services.dialogue`), set before it enters the tree.

## Where things go

| What | Where | Format |
|---|---|---|
| Your version of a screen | `res://screens/<id>_screen.tscn` (any path) | a scene inheriting the engine's, or any scene whose root extends the screen's class |
| The choice of your scene | *Project Settings*: *wildgrass/screens/&lt;id&gt;* | the scene's path |
| A new screen | `res://screens/<name>.tscn` | a scene whose root script extends `WgScreen` |

## Steps

1. **Inherit the engine's scene.** *Scene → New Inherited Scene…*, pick the engine's scene from the table below (say `res://addons/wildgrass/menu/menu_screen.tscn`). Give it your theme, frames, fonts; move its nodes. Save it as `res://screens/menu_screen.tscn`.
   - Keep the nodes the script uses, or point its node fields at yours in the Inspector (the *Nodes* group: `list` for the menu).
   - Its words are fields too (the *Texts* group): text keys you may change.
2. **Change what it does**, if needed. Select the root, *Extend Script…*, and override what the class offers (the menu's `_appear()`, `_leave()`, `_hide_for_entry()`, `_show_after_entry()`):

   ```gdscript
   extends WgMenuScreen


   func _appear() -> void:
   	modulate.a = 0.0
   	await create_tween().tween_property(self, "modulate:a", 1.0, 0.2).finished
   ```

3. **Point the setting to it.** In *Project Settings → General*, add the setting `wildgrass/screens/menu`, type *String*, value `res://screens/menu_screen.tscn`. In `project.godot`:

   ```
   [wildgrass]

   screens/menu="res://screens/menu_screen.tscn"
   ```

4. **Switch while playing**, if a scene needs another look for a while:

   ```gdscript
   Wildgrass.screens.set_scene(&"menu", "res://screens/menu_night.tscn")
   Wildgrass.screens.set_scene(&"menu", "")   # back to the setting, or the engine's
   ```

## Write a new screen

1. Make a scene: a `Control` root, full rect, a `Label` child. Attach this script:

   ```gdscript
   # res://screens/thanks_screen.gd
   extends WgScreen


   func _on_open(args: Dictionary) -> void:
   	($Label as Label).text = str(args.get("text", ""))


   func _on_input(event: InputEvent) -> bool:
   	if services.dialogue.is_action(event, "confirm"):
   		close()
   	return true
   ```

2. Register it once (an `engine_ready` hook, see [Hook into the engine](Hook-into-the-engine)), then open it and wait for it:

   ```gdscript
   Wildgrass.screens.register(&"thanks", "res://screens/thanks_screen.tscn")
   ```

   ```gdscript
   var thanks := Wildgrass.screens.open(&"thanks", {"text": "Thanks for playing!"})
   if thanks != null and not thanks.is_closed():
   	await thanks.closed
   ```

3. **The map stands still under it**, as under a scene of the reference: no event list, route or event starting by itself moves on, nor the screen's tone, flash, shake and pictures, until it closes. A screen that shows over the map and lets it go on (a banner, a picture beside a message) sets `stills_map = false` in its `_init()`. The engine's message box, item shown, field move's bar and map transitions leave the map going.

## Every screen

The engine's scenes are in `res://addons/wildgrass/`.

| Id | Scene | Class | Page |
|---|---|---|---|
| `title` | `title/title_screen.tscn` | `WgTitleScreen` | [Set up the title screen](Set-up-the-title-screen) |
| `splash` | `title/splash_screen.tscn` | `WgSplashScreen` | [Set up the title screen](Set-up-the-title-screen) |
| `language_choice` | `title/language_choice_screen.tscn` | `WgLanguageChoiceScreen` | [Set up the title screen](Set-up-the-title-screen) |
| `credits` | `title/credits_screen.tscn` | `WgCreditsScreen` | [Set up the title screen](Set-up-the-title-screen) |
| `video` | `video/video_screen.tscn` | `WgVideoScreen` | [Play a video](Play-a-video) |
| `save` | `save/save_screen.tscn` | `WgSaveScreen` | [Save the game](Save-the-game) |
| `save_slots` | `save/save_slots_screen.tscn` | `WgSaveSlotsScreen` | [Save the game](Save-the-game) |
| `menu` | `menu/menu_screen.tscn` | `WgMenuScreen` | [Add a menu entry](Add-a-menu-entry) |
| `options` | `options/options_screen.tscn` | `WgOptionsScreen` | [Add an option](Add-an-option) |
| `controls` | `controls/controls_screen.tscn` | `WgControlsScreen` | [Change the controls](Change-the-controls#the-controls-screen) |
| `naming` | `naming/naming_screen.tscn` | `WgNamingScreen` | [Set up the introduction](Set-up-the-introduction) |
| `debug` | `debug/debug_screen.tscn` | `WgDebugScreen` | [Add a debug option](Add-a-debug-option) |
| `species_view` | `debug/species_view_screen.tscn` | `WgSpeciesViewScreen` | [Add a debug option](Add-a-debug-option) |
| `message_box` | `dialogue/message_box.tscn` | `WgMessageBox` | [Show a message](Show-a-message) |
| `item_reveal` | `bag/item_reveal.tscn` | `WgItemReveal` | [Give or take an item](Give-or-take-an-item) |
| `bag` | `bag/bag_screen.tscn` | `WgBagScreen` | [Set up the bag](Set-up-the-bag) |
| `shortcuts` | `bag/shortcuts_screen.tscn` | `WgShortcutsScreen` | [Set up the bag](Set-up-the-bag) |
| `shop` | `shops/shop_screen.tscn` | `WgShopScreen` | [Open a shop](Open-a-shop) |
| `party` | `party/party_screen.tscn` | `WgPartyScreen` | [Show the party and summary](Show-the-party-and-summary) |
| `summary` | `party/summary_screen.tscn` | `WgSummaryScreen` | [Show the party and summary](Show-the-party-and-summary) |
| `trainer_card` | `party/trainer_card_screen.tscn` | `WgTrainerCardScreen` | [Show the trainer card](Show-the-trainer-card) |
| `level_up` | `party/level_up_screen.tscn` | `WgLevelUpScreen` | [Make Pokémon grow](Make-Pokemon-grow) |
| `move_teaching` | `party/move_teaching_screen.tscn` | `WgMoveTeachingScreen` | [Make Pokémon grow](Make-Pokemon-grow) |
| `move_reminder` | `party/move_reminder_screen.tscn` | `WgMoveReminderScreen` | [Make Pokémon grow](Make-Pokemon-grow) |
| `evolution` | `party/evolution_screen.tscn` | `WgEvolutionScreen` | [Make Pokémon grow](Make-Pokemon-grow) |
| `hatching` | `party/hatching_screen.tscn` | `WgHatchingScreen` | [Run a day care](Run-a-day-care) |
| `field_move` | `party/field_move_screen.tscn` | `WgFieldMoveScreen` | [Surf and ride a bike](Surf-and-ride-a-bike) |
| `boxes` | `party/boxes_screen.tscn` | `WgBoxesScreen` | [Use the PC](Use-the-PC) |
| `pokedex` | `pokedex/pokedex_screen.tscn` | `WgPokedexScreen` | [Set up the Pokédex](Set-up-the-Pokedex) |
| `pokedex_entry` | `pokedex/pokedex_entry_screen.tscn` | `WgPokedexEntryScreen` | [Set up the Pokédex](Set-up-the-Pokedex) |
| `world_map` | `maps/world_map_screen.tscn` | `WgWorldMapScreen` | [Name places](Name-places) |
| `quests` | `story/quest_book_screen.tscn` | `WgQuestBookScreen` | [Set up a quest](Set-up-a-quest) |
| `battle` | `battle/battle_screen.tscn` | `WgBattleScreen` | [Tune battles](Tune-battles) |
| `battle_transition` | `battle/battle_transition.tscn` | `WgBattleTransition` | [Tune battles](Tune-battles) |
| `graveyard` | `battle/graveyard_screen.tscn` | `WgGraveyardScreen` | [Tune battles](Tune-battles#the-nuzlocke-mode) |
| `hall_of_fame` | `hall_of_fame/hall_of_fame_screen.tscn` | `WgHallOfFameScreen` | [Enter the Hall of Fame](Enter-the-Hall-of-Fame) |
| `mystery_gift` | `mystery_gift/mystery_gift_screen.tscn` | `WgMysteryGiftScreen` | [Give mystery gifts](Give-mystery-gifts) |
| `mystery_gift_online` | `mystery_gift/mystery_gift_online_screen.tscn` | `WgMysteryGiftOnlineScreen` | [Give mystery gifts](Give-mystery-gifts) |
| `mystery_gift_received` | `mystery_gift/mystery_gift_received_screen.tscn` | `WgMysteryGiftReceivedScreen` | [Give mystery gifts](Give-mystery-gifts) |
| `mystery_gift_opening` | `mystery_gift/mystery_gift_opening_screen.tscn` | `WgMysteryGiftOpeningScreen` | [Give mystery gifts](Give-mystery-gifts) |
| `transition_none` | `maps/transitions/none.tscn` | `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `transition_fade` | `maps/transitions/fade.tscn` | a `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `transition_dissolve` | `maps/transitions/dissolve.tscn` | a `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `transition_circle` | `maps/transitions/circle.tscn` | a `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `transition_sweep` | `maps/transitions/sweep.tscn` | a `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `transition_zoom` | `maps/transitions/zoom.tscn` | a `WgTransition` | [Connect maps with doors](Connect-maps-with-doors) |
| `location_banner` | `maps/location_banner.tscn` | `WgLocationBanner` | [Name places](Name-places) |
| `mining` | `mining/mining_screen.tscn` | `WgMiningScreen` | [Set up the mining game](Set-up-the-mining-game) |
| `picture_puzzle` | `games/picture_puzzle_screen.tscn` | `WgPicturePuzzleScreen` | [Set up a picture puzzle](Set-up-a-picture-puzzle) |
| `slot_machine` | `games/slot_machine_screen.tscn` | `WgSlotMachineScreen` | [Set up a slot machine](Set-up-a-slot-machine) |
| `voltorb_flip` | `games/voltorb_flip_screen.tscn` | `WgVoltorbFlipScreen` | [Set up Voltorb Flip](Set-up-Voltorb-Flip) |
| `quest_banner` | `story/quest_banner.tscn` | `WgQuestBanner` | [Set up a quest](Set-up-a-quest) |
| `radar_counter` | `wild/radar_counter.tscn` | `WgRadarCounter` | [Set up the Poké Radar](Set-up-the-Poke-Radar) |
| `timer` | `events/timer_display.tscn` | `WgTimerDisplay` | [Event commands](Event-commands#the-timer) |

The two banners, the timer and the Poké Radar's counter are not screens: they show over the map without taking a key or stopping anyone, and their scene's root must be a `WgLocationBanner`, a `WgQuestBanner`, a `WgTimerDisplay` or a `WgRadarCounter`. They are replaced the same way, through *wildgrass/screens/location_banner*, *wildgrass/screens/quest_banner*, *wildgrass/screens/timer* and *wildgrass/screens/radar_counter*.

A Studio project draws many of these screens as Studio does, through ready-made scenes the settings point to (see [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

## What a screen overrides

`WgScreen`:

| Member | Does |
|---|---|
| `_on_open(args)` | called once added, with the dictionary given to `open()` |
| `_on_close()` | called just before it goes |
| `_on_input(event)` | the keys, for the top screen only; return true if taken. A key not taken reaches the screen beneath only if `_lets_input_through()` returns true |
| `static _prepare(services)` | called once as the game starts, its scene read: build ahead what each opening would (fonts, frames) |
| `_repeats(key)` | false keeps a held key (`up`, `left`…) from repeating on this screen |
| `_repeat_pace(key)` | seconds a held key waits before going again (x), then between two (y); zero: the config's `repeat_delay` and `repeat_interval` |
| `take_quietly()` | called in `_on_input`: the key taken plays no sound |
| `_takes_pointer_keys()` | true: the right button reaches `_on_input` as the `dialogue` config's cancel, the wheel as its up and down, before any button or list under the pointer (see [Mouse](Change-the-controls#mouse)) |
| `close()`, `is_closed()`, signal `closed` | closes it; `closed` is emitted once |
| `crossfade` | seconds the screen takes to show over the picture before it, and to go (0: at once) |
| `crossfade_back` | seconds a screen opened over this one takes to fade back to it; below 0: its own `crossfade` |
| `keep_on_close` | closing hides it instead of freeing it; `Wildgrass.screens.reopen(screen, args)` shows it again |
| `screen_name`, `services` | the id it opened under; the engine's services |

## The screens in code

| Call | Does |
|---|---|
| `open(id, args = {})` | opens the screen on top; null, logged, for an unknown id, a missing scene, or a root that is no `WgScreen`; null too, nothing logged, once the game quits (`is_ending`) |
| `register(id, path)` | declares a screen and its default scene |
| `set_scene(id, path)` | the scene used from now on; `""` removes it |
| `scene_path(id)` | the scene `open()` would use |
| `top()`, `stack()`, `is_open(id)` | the top screen; every open screen, bottom first; whether one of that id is open |
| `took_input()` | true in the frame a screen took a key, even if it closed since: do not act on that key again |
| `is_crossfading()` | true while a crossfade plays |
| signals `screen_opened(id, screen)`, `screen_closed(id)`, `input_taken(event)` | a screen opened, closed, took a key |

## Check it

Play and open the screen. A wrong setting is logged on the `screens` channel, and the screen does not open: `bag: no scene at res://ui/my_bag.tscn`, or `bag: the root of res://ui/my_bag.tscn is not a WgScreen`.

## See also

- [Configure the engine](Configure-the-engine): every project setting.
- [Change the controls](Change-the-controls): the keys a screen reads (`is_action`).
- [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio): the Studio scenes.
