This page covers the Studio module's screens: the message box, the pause menu and the other screens drawn as Pokémon Studio draws them, the `look` config they are drawn with, and the settings that point the engine to them.

> **Example:** your game was made in Studio and its players know its menu: buttons sliding in from the right over the blurred map, a rocking icon. You point *wildgrass/screens/menu* to the module's menu scene, and the pause menu is Studio's again, its entries still the engine's.

## Principle

The engine's screens are plain and replaceable ([Replace a screen](Replace-a-screen)). The Studio module gives most of them ([the list](#the-screens)) drawn as Studio draws them, on 320 × 240: each a scene that **inherits the engine's screen**, so what the screen shows and does stays the engine's (the bag's pockets, the menu's entries and conditions, the save slots…); only how it is drawn changes.

- A screen is used once its setting *wildgrass/screens/<id>* names its scene. Nothing changes until you set it; you may set some and not others.
- They are drawn with the **`look` config** (a `WgStudioLookConfig`): Studio's fonts, its windowskins cut in nine, and the pictures of `graphics/interface/`. The maps import writes it and copies the files; a Studio project read in place gets it from its `Data/` folder.
- Every font and picture is read once, then kept for the game.
- Studio's screens come and go as Studio's do: the party, bag, summary, Pokédex list, options, save, load, naming, trainer card, shortcuts, move-teaching, move reminder, shop, quest book, town map, battle, evolution and hatching screens crossfade over 16 ticks from what was shown; back to the menu, 8 ticks; the menu slides instead.
- Their words are the engine's keys (`wg.bag.key_quit`…): each scene names them in the Inspector, under *Texts*.

## Where things go

| What | Where | Format |
|---|---|---|
| The look | `res://config/look.json` or `.tres` | `WgStudioLookConfig` |
| Fonts | `res://fonts/` (the look's `fonts_folder`) | TTF, Studio's `Fonts/` |
| Windowskins | `res://graphics/windowskins/` (`skins_folder`) | PNG, Studio's; `_colors.png` the palette |
| The screens' pictures | `res://graphics/interface/` (`interface_folder`) | PNG, as Studio's `graphics/interface/` names them (`team/frame`, `bag/…`, `menu_button`, `menu_icons`, `tcard/…`…) |
| Battle backgrounds | `res://graphics/battlebacks/` | PNG or GIF, every one of Studio's: `back_grass`, `back_cave`, their moments' and trainers' (`back_grass_night`)…; a GIF plays round and round in place of the picture of its name |
| The frames a player picks | `res://config/dialogue.json`, `frames` | written by the import from the look |
| The screens' scenes | `res://addons/wildgrass/studio/look/` | `.tscn` |

## Steps

1. **Import the maps** ([Studio: import a project](Studio-Import-a-project)). Among its lines: `Studio's look: res://config/look.json; point Project Settings > …`, and the settings to point. It copied the fonts, windowskins and pictures and had Godot import them.
2. **Point the screens.** In *Project Settings → General*, add each setting of the table below, type *String*, and give it its scene's path, for example *wildgrass/screens/menu* = `res://addons/wildgrass/studio/look/studio_menu_screen.tscn`. Or paste the lines into `project.godot`:

   ```ini
   [wildgrass]

   screens/message_box="res://addons/wildgrass/studio/look/studio_message_box.tscn"
   screens/menu="res://addons/wildgrass/studio/look/studio_menu_screen.tscn"
   ```

3. **Give the words** the screens show: their keys in your translations ([Translate your game](Translate-your-game)). To use other keys, inherit the scene (*New Inherited Scene*), change its *Texts* in the Inspector, and point the setting to your scene.
4. **Play.** Open the menu (V or Escape with Studio's keys): it slides in.

## The screens

Each scene is `res://addons/wildgrass/studio/look/<scene>.tscn`.

| Setting *wildgrass/screens/…* | Scene | Class | Draws |
|---|---|---|---|
| `message_box` | `studio_message_box` | `WgStudioMessageBox` | the box, 316 × 48, two lines; the speaker's window; the choices, a price ending one (`50 Coins: 1000$`) at its right end in the text's colour; the waiting arrow; the money window; faces and city pictures; the number asked and its cost; a frame with a [message kit](#message-kits) as the kit draws it |
| `menu` | `studio_menu_screen` | `WgStudioMenuScreen` | a button per entry against the right, its icon rocking while chosen, the map blurred |
| `menu` | `studio_column_menu_screen` | `WgStudioColumnMenuScreen` | the older column: the entries in a 96-wide window of the player's message frame in the top right corner, fitting them, Studio's cursor, the first entry at each opening (in the skin a [message kit](#message-kits) names for it); offered beside the sliding menu by the options' `menu_styles` ([Add an option](Add-an-option)) |
| `bag` | `studio_bag_screen` | `WgStudioBagScreen` | the pockets' bar, the bag's drawing, a sliding list, the item's compact or wide info, the search bar |
| `party` | `studio_party_screen` | `WgStudioPartyScreen` | six places in two columns, each a `WgStudioPartyPlace` (the screen's `place_scene`, `studio_party_place.tscn`) |
| `boxes` | `studio_boxes_screen` | `WgStudioBoxesScreen` | the PC ([Use the PC](Use-the-PC)): the box on its wallpaper (`pc/f_<n>`, its name on `pc/t_<n>`), the party's or battle box's places, each a `WgStudioBoxPlace` (`studio_box_place.tscn`), the view's band, the hand bobbing and gliding, the details panel (`WgStudioBoxDetails`) sliding up, the key bar, the impossible choices left out as the bag's and the party's |
| `summary` | `studio_summary_screen` | `WgStudioSummaryScreen` | the memo, stats, moves, contest and ribbons pages |
| `pokedex` | `studio_pokedex_screen` | `WgStudioPokedexScreen` | the list, the face panel, seen and caught |
| `pokedex_entry` | `studio_pokedex_entry_screen` | `WgStudioPokedexEntryScreen` | a species' entry |
| `level_up` | `studio_level_up_screen` | `WgStudioLevelUpScreen` | the stats' window, 140 × 180, on the right |
| `move_teaching` | `studio_move_teaching_screen` | `WgStudioMoveTeachingScreen` | the move to forget, over the blurred map |
| `move_reminder` | `studio_move_reminder_screen` | `WgStudioMoveReminderScreen` | the move reminder: the Pokémon's name, gender, level, icon and stats (the nature's in colours 22 and 23), five rows of moves following the cursor, the move's details; left alone, its question on the bottom line; each key button clickable |
| `evolution` | `studio_evolution_screen` | `WgStudioEvolutionScreen` | the front pictures over a battle background chosen by the system tag under the player |
| `hatching` | `studio_hatching_screen` | `WgStudioHatchingScreen` | an egg hatching ([Run a day care](Run-a-day-care#eggs-hatching)): the egg, then the Pokémon, each standing on the screen's centre, over the evolution's background |
| `field_move` | `studio_field_move_screen` | `WgStudioFieldMoveScreen` | the field move bar: five bands, the player handing its Pokémon over (its look's `pokecenter` sheet), the strobes, the front picture crossing ([Surf and ride a bike](Surf-and-ride-a-bike)) |
| `graveyard` | `studio_graveyard_screen` | `WgStudioGraveyardScreen` | the Nuzlocke mode's graveyard: the Hall of Fame's black background and text window, the words in font 0, white with no shadow ([Tune battles](Tune-battles#the-nuzlocke-mode)) |
| `hall_of_fame` | `studio_hall_of_fame_screen` | `WgStudioHallOfFameScreen` | the Hall of Fame: the reference's `hall_of_fame/` pictures, each type's background and window row by its number, the silhouette in the reference's colours, `male` or `female`, the words in font 0, white with no shadow ([Enter the Hall of Fame](Enter-the-Hall-of-Fame)) |
| `mystery_gift` | `studio_mystery_gift_screen` | `WgStudioMysteryGiftScreen` | the mystery gifts' menu ([Give mystery gifts](Give-mystery-gifts)): the lines in `mystery_gift/win_main`, the cursor `cursor_main` round one, the code looked for in `win_code`, the title `overlay_<language>`; the naming screen shows the character `gift_char` if the project has it |
| `mystery_gift_online` | `studio_mystery_gift_online_screen` | `WgStudioMysteryGiftOnlineScreen` | the gifts of the list: six in `mystery_gift/win_result`, the arrow swinging at the chosen one, the scroll bar |
| `mystery_gift_received` | `studio_mystery_gift_received_screen` | `WgStudioMysteryGiftReceivedScreen` | the gifts received: the list sliding a line at a time, the one opened unfolding over what it held, four places `mystery_gift/win_gift` a page |
| `mystery_gift_opening` | `studio_mystery_gift_opening_screen` | `WgStudioMysteryGiftOpeningScreen` | a gift opening: `mystery_gift/anim_gift` falling on `anim_ground`, a white flash, then its window |
| `options` | `studio_options_screen` | `WgStudioOptionsScreen` | the description window, four option buttons, the list scrolling |
| `controls` | `studio_controls_screen` | `WgStudioControlsScreen` | the controls ([Change the controls](Change-the-controls#the-controls-screen)): `key_binding/overlay_<language>`, `key_binding/cadre`, eight rows shown, the list scrolling, each row's keys in `pokedex/key_short` and its pad button in `pokedex/key_short_xbox`, the blue and red selectors; Studio's A, B, X, Y and directions first; Reset on Studio's Y; a key or a button no picture shows refused, "Invalid key" |
| `save` | `studio_save_screen` | `WgStudioSaveScreen` | a row of save cards; confirm asks whether to save, then whether to write over a game, on the bottom line with Yes and No buttons, and says the game saved (the engine's switches `ask_to_save`, `ask_to_overwrite`, `say_saved` in the Inspector turn each off) |
| `save_slots` | `studio_save_slots_screen` | `WgStudioSaveSlotsScreen` | the load screen: a row of cards going round; confirm plays at once |
| `trainer_card` | `studio_trainer_card_screen` | `WgStudioTrainerCardScreen` | the panels, the player's picture, region 1's eight badges won, the start date, money, name, id, badges and play time; quit alone, cancel or a click on it |
| `shop` | `studio_shop_screen` | `WgStudioShopScreen` | the money window, the banner in the game's language, three buttons sliding a line at a time (four for Pokémon), the item's or Pokémon's window, the scroll bar; the background unless a script hides it |
| `quests` | `studio_quest_book_screen` | `WgStudioQuestBookScreen` | the quest book: each category's list of seven buttons under the frame, sliding a button at a time and faster held, the lists sliding out and in from one category to the next; the first button unfolding over the description, the earnings (four a page, money with the icon of Studio's item 223, `money_item`) and the goals, the goal still to do under them |
| `world_map` | `studio_world_map_screen` | `WgStudioWorldMapScreen` | the world map ([Name places](Name-places)): the map in its area 257 × 168 at (49, 37) under `worldmap/frame`, centred if smaller, scrolling with the cursor if larger, halved toward the area's middle by the zoom; the cursor (`worldmap/cursor`) crossing a cell in five frames on the directions held, diagonals too, blinking; the zones' cells cut from `worldmap/zones` by their neighbours, pulsing red; the player's marker (`worldmap/player_icons/<appearance set>_<m or f>`, else `default`), the roamers' (`worldmap/pokemons_icons/<sheet>`) and a script's (`worldmap/icons/`), copied by the import; the zone's name, the region's, the species' or the town map's icon, the keys; "Unknown Zone" in the `message` window. From the Pokédex entry it shows at once |
| `mining` | `studio_mining_screen` | `WgStudioMiningScreen` | the mining game ([Set up the mining game](Set-up-the-mining-game)): the wall's tiles (`mining_game/tiles`, a cell per layer left) over the items' and irons' pictures (`mining_game/items/<item>`, `mining_game/irons/<iron>`), turned as they lie; the cracks along the top for the give spent; the tools' buttons on the right, the one in hand lit, flashing when taken; the tool swung over the cell and its spark; the cursor (`mining_game/keyboard_cursor`, else the engine's frame); a black curtain falling and rising as it opens, falling for good with the wall. No crossfade, as the reference. The import copies the whole `mining_game` folder |
| `credits` | `studio_credits_screen` | `WgStudioCreditsScreen` | the credits ([Set up the title screen](Set-up-the-title-screen#the-credits-config)): a line or a name in font 0, colour 10, shadowed; a title in font 20, outlined, in colour 11 (`#`, the chief's and leaders'), 12 (`##`) or 13 (`###`); each centred by its ink, a line's columns 10 from the middle; the splash turning about its middle; what shows and when, the engine's |
| `picture_puzzle` | `studio_picture_puzzle_screen` | `WgStudioPicturePuzzleScreen` | the ruins' picture puzzle ([Set up a picture puzzle](Set-up-a-picture-puzzle)): `puzzle_ruines fond` tiled over the screen, `fond2` at (112, 72), each piece its square of the picture on its cell from (88, 48), the one held over the others; the cursor `curseur`, `curseur_b` while a piece is held, see-through as it blinks off |
| `slot_machine` | `studio_slot_machine_screen` | `WgStudioSlotMachineScreen` | the casino's slot machine ([Set up a slot machine](Set-up-a-slot-machine)): `casino/base`, the quit button alone at the bottom, clickable while betting; the coins and the bet in the digits `casino/n0` to `n9`; the reels in `casino/v1` to `v7`, a little see-through |
| `voltorb_flip` | `studio_voltorb_flip_screen` | `WgStudioVoltorbFlipScreen` | Voltorb Flip ([Set up Voltorb Flip](Set-up-Voltorb-Flip)): `voltorbflip/empty_board`, the title, coins and level in bold; the cards of `voltorbflip/tiles` narrowing and widening as they turn, their memo marks; the lines' counters in `voltorbflip/numbers`; the gliding cursor; the points and the blast of `voltorbflip_number` and `voltorbflip_explode`; `transparent_black` while asking to play |
| `shortcuts` | `studio_shortcuts_screen` | `WgStudioShortcutsScreen` | over the map blurred, a row per key, up the highest: the item's icon, its name, `ｘ` and its count, the key's picture; quit alone; a click on a row uses its item |
| `naming` | `studio_naming_screen` | `WgStudioNamingScreen` | the name typed, the character's sheet or the Pokémon's icon, the hint |
| `location_banner` | `studio_location_banner` | `WgStudioLocationBanner` | the place's panel (windowskin `panel_<id>`) moving down from the top |
| `item_reveal` | `studio_item_reveal` | `WgStudioItemReveal` | a key item received ([Give or take an item](Give-or-take-an-item)): its icon in a 48 × 48 window of the player's message frame, across the middle just above the message box (below it when the box stands at the top), fading in and out in 0.2 s; a [message kit](#message-kits) has its own window |
| `debug` | `studio_debug_screen` | `WgStudioDebugScreen` | the debug tools ([Add a debug option](Add-a-debug-option)): the drifting background, the page's title in a band across the top, the lines in a window of the player's message frame, ten at a time, following Studio's cursor; confirm and cancel at the bottom |
| `quest_banner` | `studio_quest_banner` | `WgStudioQuestBanner` | a quest told ([Set up a quest](Set-up-a-quest#the-banner)), in the window style: a window of the player's message frame centred at the top, its words in colour 13 (12 for a quest failed), the quest's name below in colour 0; in the lines style, the reference's |
| `timer` | `studio_timer` | `WgStudioTimer` | the events' timer ([Event commands](Event-commands#the-timer)): `MM:SS` in font 0, colour 9, shadowed, centred in the 48 pixels at the top right |
| `battle` | `studio_battle_screen` | `WgStudioBattleScreen` | the box, the bars, the four buttons, the moves, a double's targets, an ability's or an item's banners, the party balls and the ball thrown (its item's sheet in `graphics/ball/`, copied by the import) as Studio's, over the reference's background (`graphics/battlebacks/`: the event's, else the system tag's under the player, each in its moment's and its trainer's forms first; its GIF plays if it has one), the player from behind (`graphics/battlers/`, actor 1's battler or the appearance set) throwing its first Pokémon, a trainer's VS of the reference's pictures (a `WgStudioBattleVs`: `graphics/interface/transitions/battle_bg`, `battle_deg`, `battle_halo1` and `battle_halo2`, its artworks to come with the trainers' import), the last item used on the menu's X button and its panel (`graphics/interface/battle/button_x`, `last_item_box`), a triple's `_3v3` bars and targets (`battlebar_actor_3v3`, `bars_hp_3v3`, `target_bar_enemy_3v3`…) and its Shift on the X button (`button_y`'s picture), a rotation battle's three above the moves on the player's `target_bar_player_3v3` (a row from (3, 48), the one whose moves show lit), and the experience gained on the reference's screen (`graphics/interface/battle/expbar`, `bars_exp_distrib`, `exp_level_up` and `exp_stats_bar`: every gauge at once, then each level's stats until Confirm); it moves as the reference's: the buttons and the moves go out to the right in 0.1 s before what is chosen happens, the bars slide in from their edge and back out in 0.2 s, the Pokémon choosing bounces down 5 pixels and back in 1.2 s, its bar up, and the message window's words fade in, the whole window fading out after each message |
| `battle_transition` | `studio_battle_transition` | `WgStudioBattleTransition` | the transition into a battle over the map, chosen by variable 31: for a wild battle the first games' flashes and sheet (0, and an id it does not know), or the same with the second games' (1), Crystal's (2), the fourth games' (5) or their cave's (6) sheet, or the map split in lines going either way (3, the third games', one line at a time; 4, the fourth games', six; over `transitions/black_screen`), or a picture going black as its pixels say (10, the third games' caves, `transitions/ruby_saphir_wild`; 9, the fourth games', `diamant_perle_wild`, the map zooming meanwhile), or on the sea the map waving (7, the fourth games', bubbles, a wave and black rising over it, `transitions/heartgold_soulsilver_sea_wild_01` and `_02`; 12, Diamond's, `transitions/diamant_perle_sea_wild` going black over it; 11, the fifth generation's, rippling), or the map pinched then zoomed (8, the fifth generation's); for a trainer's the first games' screen going black a cell of `graphics/interface/transitions/rby_trainer` at a time (2, and an id it does not know), the sixth generation's black tiles (0), or the wild ones' flashes then a picture going black as the caves' (5, the third games', `transitions/ruby_saphir_trainer`; 6 and 7, the Battle Frontier's, `battle_frontier_vertical` and `battle_frontier_horizontal`), or two flashes then a sheet's cell growing and turning, then its cells and a second sheet's (1, Diamond's, `transitions/diamant_perle_trainer_01` and `_02`; 4, the fourth games', `heartgold_soulsilver_trainer_01` and `_02`), or the wild ones' flashes over a ball, then Crystal's sheet (8, Red's, `transitions/pokeball_gold`), or the map zoomed a little then pinched, without flashes (9, the fifth generation's), or the trainer's `vs_bar`, `transitions/vs_white` beating, its `mugshot` and its name, then white (3, Diamond's gym leaders'; 10, the fourth games', their bar faster, `transitions/vs_red_crossed` half its size and shaking), or Team Rocket's strobes, then the map opening on `transitions/hgss_bg_1` and `hgss_bg_2`, the trainer's `mugshot` and its name passing (11). Each sheet shows the cell nearest to the time passed, as the reference's. |

**The key buttons** at the bottom of a screen take a click, as the reference's: pressed, a button shows pressed; let go on it, its key is pressed on the screen, with the key's sound, A confirm, B cancel, X and Y `ui_focus_next` and `ui_focus_prev`, the arrows and L and R theirs. A greyed button takes none, nor a bar under another screen. A screen of yours built on the frame (`add_keys()`) gets it; `set_keys(words, cells, greyed, actions)` gives other actions than the pictures', and `add_keys(screen, words, cells, false)` leaves the clicks to the screen.

The quests' banner: the import writes `config/quest_banner.json` from the look (the window style, and for the reference's lines, set with `"style": "lines"`, its picture, colors and font). The title, the shortcuts and the item reveal are the engine's own.

**Their words**, in the Inspector under *Texts* (the defaults are keys):

| Class | Fields |
|---|---|
| `WgStudioBagScreen` | `key_action_text`, `key_give_text`, `key_use_text` (in a battle), `key_plant_text`, `key_sell_text`, `key_info_text`, `key_sort_text`, `key_quit_text`, `key_cancel_text` (`wg.bag.key_…`) |
| `WgStudioPartyScreen` | `key_info_text`, `key_move_text`, `key_move_item_text`, `key_cancel_text`, `key_confirm_text` (`wg.party.key_…`) |
| `WgStudioBoxesScreen` | `key_select_text`, `key_quit_text`, `key_details_text`, `key_swap_text`, `key_previous_text`, `key_next_text`, `key_clear_text`, `key_options_text`, `key_cancel_text`, `key_move_text` (`wg.pc.key_…`) |
| `WgStudioBoxDetails` | `no_item_text` (`wg.summary.no_item`) |
| `WgStudioSummaryScreen` | `button_next_text`, `button_memo_text`, `button_stats_text`, `button_moves_text`, `button_quit_text`, `button_select_text`, `button_switch_text`, `button_confirm_text`, `button_cancel_text`, `button_contest_text`, `button_ribbons_text`, `button_title_text` (`wg.summary.button_…`) |
| `WgStudioMoveReminderScreen` | `button_select_text`, `button_next_text`, `button_quit_text` (`wg.summary.button_…`), `button_previous_text` (`wg.reminder.button_previous`), `nature_text`, `stat_texts` (`wg.summary.…`); the rest the engine's reminder's |
| `WgStudioPokedexScreen` | `button_infos_text`, `button_list_text`, `button_quit_text`, `seen_text`, `caught_text` |
| `WgStudioPokedexEntryScreen` | `number_word` (`wg.pokedex.number`), `button_habitat_text`, `button_forms_text`, `button_cry_text`, `button_back_text` |
| `WgStudioOptionsScreen` | `key_quit_text` (`wg.options.key_quit`) |
| `WgStudioControlsScreen` | `column_key_text`, `column_description_text`, `column_binding_text`, `key_change_text`, `key_select_text`, `key_reset_text`, `key_quit_text`, `key_cancel_text`, `invalid_text` (`wg.controls.…`); `reset_action` (`ui_focus_prev`, Studio's Y) |
| `WgStudioSaveScreen` | `card_title_text`, `damaged_title_text`, `new_card_text`, `badges_text`, `pokedex_text`, `time_text` (`wg.slots.…`), `key_save_text` (`wg.save.key_save`), `key_quit_text`, `yes_text` (`wg.yes`), `no_text` (`wg.no`); the engine's screen's words, its questions set to shorter keys that fit the bottom line (`save_text` `wg.save.line_question`, `overwrite_text` `wg.save.line_overwrite`) |
| `WgStudioSaveSlotsScreen` | `card_title_text`, `damaged_title_text`, `badges_text`, `pokedex_text`, `time_text`, `key_quit_text` (`wg.slots.…`) |
| `WgStudioQuestBookScreen` | `prize_count_text` (an earning's count, `x{count}`); the rest the engine's book's (`wg.quests.…`) |
| `WgStudioShopScreen` | `money_title_text` (`wg.money.title`, written before " :") |
| `WgStudioTrainerCardScreen` | `started_word_text`, `id_word_text`, `time_separator_text`, `key_quit_text` (`wg.card.…`), `badges_word_text`, `time_word_text` (`wg.slots.badges`, `wg.slots.time`) |

## The look config

`res://config/look.json` (a `WgStudioLookConfig`). The import writes it whole from the Studio project, and writes it again at each maps import: the fields your game sets itself go in the extras, under `configs`, `look` ([Your own content](Studio-Import-a-project#your-own-content-the-extras)), and are kept.

| Field | Default | Meaning |
|---|---|---|
| `fonts_folder` | `res://fonts/` | where the fonts are |
| `skins_folder` | `res://graphics/windowskins/` | where the windowskins are |
| `interface_folder` | `res://graphics/interface/` | where the screens' pictures are; the evolution's backgrounds are in `../battlebacks/` beside it |
| `fonts` | `{"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16}}` | each font id: its file, its size and line height in game pixels; font 0 writes messages, choices and names, a message's lines font 0's line height apart whatever the font's own height |
| `builders` | `generic`: `[16, 16, 8, 8, 16, 8]`; `message_box`: `[14, 7, 8, 8, 16, 8]` | how a windowskin is cut in nine: `[x, y, width, height, left, top(, right, bottom)]`; `message_box` for a skin named `m_…`, `generic` for the others |
| `frames` | `[{"skin": "message", "name": "X/Y"}]` | the message frames a player picks in the options; the first is the default |
| `message_kits` | none | a frame's skin → its [message kit](#message-kits) |
| `message_lines` | `2` | the message box's lines |
| `border` | `2` | the box's spacing from the screen's edges, in pixels |
| `text_color`, `shadow_color` | `#101821`, `#d0d0c8` | a message's text and its shadow |
| `battle_platforms` | `false` | whether a battle's Pokémon stand on [platforms](#battle-platforms) |
| `foe_platform_shift`, `player_platform_shift` | `{"x": 0, "y": 0}` | how far each platform is from its place, in game pixels; a positive `y` is lower |
| `menu_icons` | `pokedex` 0, `pokemon` 1, `bag` 2, `trainer_card` 3, `options` 4, `save` 5, `exit` 6 | a menu entry's row in `menu_icons.png`; an entry with none shows no icon |
| `menu_girl_bag` | `7` | the Bag's row when a girl is played |
| `pocket_icons` | none | a pocket → its cell, from 0, in the bag's sheets ([a pocket of your own](#a-pocket-of-your-own)); one not named shows Studio's own cell, a pocket of yours the Items' |
| `type_rows` | `normal` 1 … `fairy` 18 | a type's row in the types' sheet (`types_<language>.png`) |

```json
{
	"fonts": { "0": { "file": "PokemonDS.ttf", "size": 13, "line": 16 } },
	"frames": [{ "skin": "message", "name": "X/Y" }, { "skin": "m_1", "name": "Gold" }]
}
```

### Battle platforms

With `battle_platforms` on, the background `back_<name>.png` of `graphics/battlebacks/` comes with two pictures of the same folder:

| Picture | Under | Placed by |
|---|---|---|
| `ground_<name>.png` (128×64) | the foe's Pokémon | its middle |
| `ground_<name>_back.png` (256×32) | the player's | its top: a taller picture goes further down, under the buttons |

A background without them shows none. In a double or a triple, one platform a side, in the middle of its places.

Outside, a background and its platforms may each have forms for the time of day: `_morning`, `_day`, `_sunset` and `_night` after the name (`back_grass_night.png`, `ground_grass_night.png`, `ground_grass_night_back.png`). The morning without its own takes the day's, the evening the night's, then the picture without a form. The time is the `daytime` config's moment (`dawn`, `day`, `dusk`, `night`), or switches 10 to 14 in a game that uses them.

**Frames from the events.** Studio's scripts change the frame without the player's choice ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)): `scene.message_window.windowskin_overwrite = "m_18"` for the next message only, `game_system.windowskin_name = "m_22"` for every message of the events until changed (`null` gives the player's frame back), as the event command Change Windowskin (`WgEventMessageStyle`). A skin no frame lists (`m_21`, `m_22`) is cut as the frames are, once, from `skins_folder`.

```gdscript
extends "res://addons/wildgrass/studio/studio_script_context.gd"


func run() -> void:
	game_system.windowskin_name = "m_22"
	await say("The stones glow.")
	game_system.windowskin_name = null
```

## Message kits

A frame may come with a **kit**: its own box, name plate, choices, selector, arrow and item window. The player picks it in the options like any other frame; one without a kit stays Studio's.

In a kit's frame the speaker's name is centred on its plate (unless the `dialogue` config's `speaker_style` or the message gives the name another frame), two or three choices stand side by side above the box (left and right move between them, as up and down do), a selector goes around the chosen one, and a key item received shows in the kit's own window. More choices, or ones too wide, make a column.

1. **Draw the pictures**, beside the windowskins (`skins_folder`), named after the frame's skin. With a skin `kit_wood`:

   | Picture | What it is |
   |---|---|
   | `kit_wood.png` | the box, cut in nine by `frame` |
   | `kit_wood_name.png` | the name plate, cut by `name` |
   | `kit_wood_button.png` | a choice, cut by `button` |
   | `kit_wood_item.png` | the item window, drawn at its own size |
   | `kit_wood_selector.png` | the selector, an odd square whose middle pixel stretches |
   | `kit_wood_arrow.png` | the waiting arrow, four drawings as Studio's `pause2.png`: two across, two down |

2. **Describe the kit** in the `look` config. In a game made from a Studio project, write it in `res://studio/extras/extras.json` so that the next import keeps it; name every frame of the game in `frames`, as the list replaces Studio's:

   ```json
   {
   	"version": 1,
   	"configs": {
   		"look": {
   			"frames": [{ "skin": "kit_wood", "name": "Wood" }, { "skin": "message", "name": "X/Y" }],
   			"message_kits": {
   				"kit_wood": {
   					"windows": "message",
   					"side": 2, "edge": 2, "gap": 7,
   					"frame": [16, 16, 8, 8, 16, 8, 16, 8],
   					"name": [8, 8, 8, 8, 10, 2, 10, 2], "name_width": 80,
   					"button": [8, 8, 8, 8, 10, 3, 10, 3], "button_size": [47, 22],
   					"text_color": "#fffbe0", "text_shadow": "#5a3010",
   					"colors": { "#3050c8": "#94b4f0" }
   				}
   			}
   		}
   	}
   }
   ```

3. **Import the maps again**, and pick the frame in the options.

| Field | Default | Meaning |
|---|---|---|
| `frame`, `name`, `button`, `item` | `[8, 8, 8, 8, 8, 8, 8, 8]` | how each picture is cut: `[x, y, width, height, left, top, right, bottom]`, the middle part then the text's margins |
| `side`, `edge` | `0` | the box's gap from the screen's sides, and from its bottom (or top) |
| `gap` | `7` | between the box and the name plate, the choices or the item window |
| `name_width` | `0` | the name plate's least width |
| `button_size` | `[47, 20]` | a choice's least size; all are as wide as the widest |
| `button_gap`, `button_inset` | `6`, `0` | between two choices; from the box's right |
| `button_row` | `3` | at most this many choices side by side |
| `selector_reach` | `4` | how far the selector goes out of the choice |
| `arrow` | `[17, 11]` | the arrow's top left, from the box's bottom right |
| `item_top` | `40` | the item window's top; higher if the box is in its way |
| `text_color`, `text_shadow` | white, none | the message's words and their shade |
| `name_color`, `name_shadow`, `button_color`, `button_shadow` | the text's | the same for the name and the choices |
| `colors` | none | a colour the messages name → the one written instead, to be read on this box |
| `plate_colors` | `colors` | the same for the name and the choices |
| `windows` | `message` | the skin of the windows a kit does not draw: the column menu, the debug tools, the quests' banner |

The money and number windows stay Studio's in every frame. A kit's fields can be changed without code; to draw something else, extend `WgStudioMessageBox` in a scene of your own ([below](#a-screen-of-your-own-over-studios)).

A menu entry of your own (see [Add a menu entry](Add-a-menu-entry)) gets a button like the others, with an icon once you give its row in `menu_icons`. Nine buttons fit; more need a menu scene of your own.

### A pocket of your own

A pocket you add to the bag (see [Set up the bag](Set-up-the-bag)) shows the Items' picture until `pocket_icons` gives its cell. Studio's sheets hold eight, side by side in `bag/pockets_active.png` and `bag/pockets_inactive.png`, one under the other in `bag/bag.png` and `bag/bag_girl.png`: Items 0, Balls 1, Medicine 2, TMs 3, Key Items 4, Berries 5, letters 6, Favourites 7.

- **Use one of them**: `"pocket_icons": {"crafts": 6}`.
- **Draw yours**: add a ninth cell, number 8, at the end of the two pockets' sheets, 20 pixels wide (180 in all), and of the bags' if you want a drawing of its own, 58 high (522 in all); then `"pocket_icons": {"crafts": 8}`. A sheet you leave as it is shows the Items' cell.

In a game made from a Studio project, write the field in the extras under `configs`, `look`, and name the sheets you changed under `pictures` ([Your own content](Studio-Import-a-project#your-own-content-the-extras)), so that the next import keeps them.

## A screen of your own over Studio's

To change one screen beyond its words, inherit the module's scene (*New Inherited Scene*), or extend its class in a script, and point the setting to yours, as for any screen ([Replace a screen](Replace-a-screen)). The look config is the module's: `WgStudioLookConfig` is read by every Studio screen from the `look` config, so one change there (a font, a frame) reaches them all.

To move one node without a scene of your own, wait for the screen to open:

```gdscript
func _ready() -> void:
	Wildgrass.screens.screen_opened.connect(_on_screen_opened)


func _on_screen_opened(id: StringName, screen: WgScreen) -> void:
	if id == &"summary":
		(screen.get_node(^"Top/Name") as Control).position.x += 50
```

It holds for a node the screen places once, such as the summary's name. One it places again as it runs (the bag's pockets) goes back: override what places it, in a class of your own.

## See also

- [Replace a screen](Replace-a-screen): screen ids, settings, inheriting a screen.
- [Show a message](Show-a-message): what the message box shows, frames and tags.
- [Studio: import a project](Studio-Import-a-project): the import that copies the look.
- [Studio: what runs](Studio-What-runs): what of Studio's screens waits.
