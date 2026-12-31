This page covers the Studio module: what it adds to the engine, the two import commands, what each one writes, the setting that reads a Pokémon Studio project in place, and importing again.

> **Example:** you made a region in Pokémon Studio: its species, items, quests and twenty maps with their events. You import it once into a Godot project, and the game runs on the engine with no Studio file left.

## Principle

The Studio module is `addons/wildgrass/studio/`, an import module (see [Write an import module](Write-an-import-module)). **Delete that folder and the engine runs without it**: nothing of the engine depends on it. It gives three things:

- **Two import commands** that turn a Studio project into the engine's own files: scenes, resources, configs, translations. The game then reads no Studio file. This is the way to use it: the `WildgrassSample` game is made so.
- **A layer** (`WgStudioService`) that reads a Studio project in place, while the game runs: when the Godot project is itself a Studio project, its `Data/` folder gives the engine its configs, texts and data. Maps are never read in place: they are always imported.
- **Studio's words and screens**: a script context for the events' scripts ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)) and screens drawn as Studio draws them ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).

Rules:

- An import writes the engine's files where the engine looks for them: the data import follows the *wildgrass/paths/** settings, the maps import writes to the folders of the table below, whatever they say. After it, edit the files in Godot as any other.
- **A file of the game wins.** A config file in `res://config/` wins over what the layer reads, field by field; an item resource in `res://items/` wins over a Studio item; a screen set in the settings wins over the engine's.
- Importing again writes most files again: see [Import again](#import-again).
- What the engine does not run yet is reported, never dropped: see [Studio: what runs](Studio-What-runs).

## Where things go

| What | Where | Format |
|---|---|---|
| The Studio project you import from | anywhere; you give its `Data` folder to the commands | Studio's folders: `Data/`, `graphics/`, `audio/`, `Fonts/` beside each other |
| Species, types, moves, abilities, natures, items, zones, world maps, wild groups, quests, ribbons, trainers | `res://pokemon/`, `res://types/`, `res://moves/`, `res://abilities/`, `res://natures/`, `res://items/`, `res://zones/`, `res://world_maps/`, `res://encounters/`, `res://quests/`, `res://ribbons/`, `res://trainers/` | one `<id>.tres` each, `id` Studio's dbSymbol |
| Their words, every language | `res://locale/data.csv` | a translation file Godot imports (`data.<lang>.translation`) |
| Species' pictures, item icons, ribbons, trainers' pictures | `res://graphics/` (Studio's sub-folders kept) | PNG, as Studio has them |
| Trainers' musics | `res://audio/music/` | as Studio has them |
| Cries | `res://audio/cries/` | as Studio has them |
| Maps | `res://maps/<dbSymbol>.tscn` | `WgMap` scenes |
| The maps' tiles | `res://maps/studio_tiles.tres`, `res://maps/tiles/` | one TileSet for every map; 16 px textures |
| The panoramas and fogs, the tilesets' and those events show | `res://maps/panoramas/`, `res://maps/fogs/` | PNG, as Studio has them, named in lower case |
| Messages and choices of the events | `res://maps/dialogs.csv` | a translation file (`dialogs.<lang>.translation`) |
| Common events | `res://common_events/<number>.tres` | `WgCommonEvent` |
| Character sheets, pictures, transitions | `res://graphics/characters/`, `res://graphics/pictures/`… | PNG |
| Music, ambiences, jingles, effects | `res://audio/music/`, `ambience/`, `jingles/`, `effects/` | as Studio has them; a WAV Godot cannot read written so it can (Microsoft ADPCM decoded, an extensible header holding PCM or float written plain), another left out and said; a file holding another format than its extension says (an MP3 named `.ogg`) written and named with its own, a copy an earlier import left under the old name removed |
| Emotions | `res://particles/`, `res://graphics/particles/`, `res://audio/effects/particles/` | `WgParticle` |
| The moves' animations, and those events show (Show Animation) | `res://graphics/animations/`, their sounds in `res://audio/effects/` | `WgBattleAnimation` (`<number>_<name>.tres`) beside its sheet ([Animate moves in battle](Animate-moves-in-battle)) |
| The statuses', stats', weathers' and terrains' animations, a shiny's sparkles | `res://graphics/animations/status/`, `stat_up.tres`, `stat_down.tres`, `shiny.tres`, `weather/`, `terrain/`; their sounds in `res://audio/effects/` | a `WgBattleAnimation` beside each sheet, a scene (`.tscn`) for each weather, each terrain's picture its veil |
| The dynamic lights' pictures | `res://graphics/particles/dynamic_light/` | PNG, the whole folder ([Light a dark map](Light-a-dark-map)) |
| Studio's fonts, windowskins, screen pictures | `res://fonts/`, `res://graphics/windowskins/`, `res://graphics/interface/` | TTF, PNG |
| Configs | `res://config/*.json` | see [What each command writes](#what-each-command-writes) |
| The events report | `res://maps/events.txt` | text, see [Studio: what runs](Studio-What-runs) |
| Scripts to write | `res://studio/scripts/to_translate/` | GDScript, see [Studio: write scripts by hand](Studio-Write-scripts-by-hand) |

## Steps

1. **Make the game's Godot project** and install the engine in it ([Install the engine](Install-the-engine)): copy `addons/wildgrass/` (with its `studio/` folder), enable the plugin, keep the `Wildgrass` autoload.
2. **Import the data.** From a terminal, with the Studio project's `Data` folder:

   ```bash
   godot --headless --path <game> -s res://addons/wildgrass/studio/import_data.gd -- <Studio project>/Data
   ```

   It says what it wrote, then each problem (a picture missing, a file it could not read), and ends with code 1 if there was one.
3. **Import the maps**, all of them or the ones you name by dbSymbol:

   ```bash
   godot --headless --path <game> -s res://addons/wildgrass/studio/import_maps.gd -- <Studio project>/Data [map001 map002…]
   ```

   Godot imports the pictures and sounds it copied on the way. It ends with code 1 unless every map named was imported.
4. **List the translations** in *Project Settings → Localization → Translations*: the `data.<lang>.translation` files of `res://locale/` and the `dialogs.<lang>.translation` files of `res://maps/`. Both commands say so when they wrote them.
5. **Give the engine's own words**: the menus' `wg.*` keys are your translations' (see [Translate your game](Translate-your-game)). An imported game does not take them from Studio; only a [Studio project read in place](#a-studio-project-read-in-place) does.
6. **Name Studio's script context**: in *Project Settings*, set *wildgrass/events/script_context* to `res://addons/wildgrass/studio/studio_script_context.gd`. The maps command reminds you while it is empty.
7. **Draw the screens as Studio**, if you want: point the *wildgrass/screens/** settings the maps command prints to the module's scenes ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)).
8. **Write the scripts** the maps command left in `res://studio/scripts/to_translate/`, then import the maps again ([Studio: write scripts by hand](Studio-Write-scripts-by-hand)).
9. **Start the game.** The first scene sets the player and starts the title, as any game ([Install the engine](Install-the-engine)). The maps command wrote Studio's start into `config/title.json`: *Play* starts a new game there.

   ```gdscript
   extends Node

   const PLAYER := preload("res://player.tscn")


   func _ready() -> void:
       Wildgrass.maps.traveller = PLAYER.instantiate()
       Wildgrass.title.start()
   ```

## What each command writes

`import_data.gd`:

| Written | From Studio |
|---|---|
| species, types, moves, abilities, natures, items, zones, encounter tables (`WgEncounterTable`), quests | `Data/Studio/<kind>/`; each text a key (`item.potion.name`) with its words in `data.csv` |
| moves Studio ships with values none of the main games has | the main games' value instead, while the field still holds Studio's (`addons/wildgrass/studio/studio_main_games.gd`) |
| ribbons | Studio's own list of ribbons, named by its text files, pictures from `graphics/interface/ribbons/` |
| trainers (`WgTrainer`) | `Data/Studio/trainers/`: party, bag, AI level, base money, two at a time (`vsType` 2), three at a time (`vsType` 3); name, class, won and lost texts as keys (`trainer.trainer_10.name`, `trainer_class.scout.name`); picture and artworks from `graphics/battlers/`, bar and mugshot from `graphics/battlebacks/vs_bar/`, musics from `audio/bgm/`; its `battleId`, its battles' script once translated (`00003.gd` in the `wildgrass/studio/battle_scripts` setting's folder; one not there yet is a problem the import prints once). Studio's scripts name a trainer by its number: `trainer_<number>`; a trainer whose `dbSymbol` is not that is a problem the import prints |
| `res://pokemon/index.json` | the species' index the engine reads |
| `config/pokemon.json` | highest level, effort limits (when Studio's settings give a highest level) |
| `config/bag.json` | Studio's pockets in its order, its item limit, the compact info, the battle pockets |
| `config/audio.json` | the sound design: each sound copied into its kind's folder; roles not in it, the reference's own files: `tm` `audio/me/rosa_tmobtained.ogg`, the ball's `ball_bounce`, `ball_deflect` `audio/se/pokerebond`, `ball_shake` `audio/se/pokemove`, `ball_caught`, `ball_break` `audio/se/pokeopenbreak`, the dowsing machine's `dowsing` `audio/se/nintendo`, `radar_grass` `audio/se/se_step_grass`, `radar_shiny` `audio/se/se_shiny`, poison's `poison` `audio/se/psn`, the mining game's `mining` `audio/bgm/mining_game` and its effects `audio/se/mining_game/*` |
| `config/boxes.json` | the fifteen boxes' names, the current box's variable (`variable_4`) |
| `config/title.json`, `config/credits.json` | the title (`scene_title_config`): its extra splashes, language choice, controls' delay, music and `bgmDuration` as `restart_seconds` (in seconds at the music's own rate), `introMovieMapId` as `intro_map`, the game's title as its name, `background.png` and `title.png` as background and logo, no prompt; the credits (`credits_config`). Their pictures copied from `graphics/titles/` into the game's, their musics from `audio/bgm/` into `audio/music/`. Studio's own first splash and its Play and Credits buttons are the reference's, not the project's: the title stays the engine's (see [Set up the title screen](Set-up-the-title-screen)) |
| `config/battle.json` | a doll's pictures (Substitute), `pokedex/pokefront/substitute.png` and `pokeback/substitute.png` copied into the game's `graphics/` |
| `config/safari.json` | the Safari's Bait and Mud, `ball/ball_s1.png` and `ball_s2.png` copied into the game's `graphics/` |
| `config/party.json`, `config/summary.json`, `config/daytime.json`, `config/weather.json` | the party screen and evolutions, the summary's contest and ribbon pages, day and night's switches and tones, weather on every map and a zone's coming over 40 sixtieths of a second |
| `config/display.json` | Studio's vsync (`isVsyncEnabled`), its mouse off (`isMouseDisabled`) and its pointer picture (`mouseSkin`, copied from `graphics/windowskins/`); its smooth textures and its camera always on the player are not read, the reference reading neither as the game runs |
| `config/battle_animations.json` `moves` and `defaults`, `res://graphics/animations/` | each move's animations from the reference's two tables (`Data/*_MTAT.dat` for the target, `Data/*_MTAU.dat` for the user); a damaging move the target's table leaves out plays animation 1, the `physical` and `special` `defaults`, a status move nothing. Each animation a move plays, from `Data/Animations.rxdata`, as a full form beside its sheet (from `graphics/animations/`), its sounds from `audio/se/` |
| `config/battle_animations.json` `effects`, `statuses`, `stats`, `weathers`, `terrains` | the RPG Maker animations the reference plays for Berserk Gene (475), a flinch (476), Sand Spit (494), snow (495) and the strong winds (566); the status sheets of `graphics/animations/status/` and `stat_up.png`, `stat_down.png` and `shiny.png` (a shiny's sparkles as it comes in, `effects.shiny`) as forms standing on the Pokémon's foot (toxic plays poison's, a sleeping Pokémon of the player's `sleep-back`), their sounds from `audio/se/moves/`; rain, heavy rain, sun (the harsh sun's too), sandstorm and hail as scenes of the pictures of `graphics/animations/weather/`, their sounds from `audio/se/`; the terrains' pictures of `graphics/battlebacks/terrain/` |

`import_maps.gd`:

| Written | From Studio |
|---|---|
| each map's scene: its layers, passages, system tags, terrain tags, bridges, animated tiles, links to the maps beside it, music and ambience at their volume and pitch, its tileset's panorama (`panorama`) and fog (`fog`), zone (outside where it lets the player fly and warp out; `warp_out` off where it lets no one warp out), wild encounters, events; Studio's tile ids by cell and z, with what each draws, for `gm.data` (in the root's `studio_tiles` metadata) | `Data/Studio/maps/`, `Data/Studio/maplinks/`, the Tiled maps, the map files' events and tile tables |
| the TileSet and its textures | Studio's tilesets, halved to 16 px |
| the panoramas and fogs | the panorama and fog of each map's tileset (`Tilesets.rxdata`, by the map file's `tileset_id`) and those Change Map Settings (204) shows, `graphics/panoramas/`, `graphics/fogs/` |
| the animations events show (`res://graphics/animations/`) | the RPG Maker animations Show Animation (207) plays, from `Data/Animations.rxdata`, as the moves' with their sheets and sounds; each written once, as the first event showing it is imported |
| common events | the project's common events |
| emotions (`res://particles/`) | Studio's particles |
| `config/map.json` `numbers` | each Studio map's number and dbSymbol, for transfers by variables |
| `config/title.json` `start_map`, `start_cell`, `start_direction` | Studio's start |
| `config/movement.json` | Studio's walk and run paces and the walking cadence; the swamps' paces and the deep swamp's hold, half the time for 4 to 7 turns; the `menu` and `run` actions; the characters' shadow, `0 ombre translucide` (copied with the sheets), worn while switch 2 is on as a map is built, none on an event whose name starts with `§` or `¤` (`casts_shadow` off) |
| `studio/actors.json` | the character sheet of each of Studio's actors (`Actors.rxdata`), for those variable 18 has follow the player; their sheets copied with the others |
| `config/battle.json` | the battles' switches and variables, common event 3 after a defeat (see [Studio's switches and variables](#studios-switches-and-variables)) |
| `config/nuzlocke.json` | the Nuzlocke mode on while switch 16 is, a defeat allowed while switch 46 is ([Tune battles](Tune-battles)) |
| `config/safari.json` | the Safari while variable 50 is at 5 ([Set up a Safari Zone](Set-up-a-Safari-Zone#run-the-visit-yourself)) |
| `config/ride.json` | the surfing events: common events 9 and 10, 26 for a waterfall and 28 for a whirlpool; walking into water surfs while switch 4 is on ([Surf and ride a bike](Surf-and-ride-a-bike)) |
| `config/particles.json` | the set of particles named by variable 9, `terrain_N` ([Show an emotion](Show-an-emotion)) |
| `config/reflections.json` | the reflections drawn under the tiles, off on the maps entered while switch 51 is on ([Add life to a map](Add-life-to-a-map)) |
| `config/pokedex.json` | the list opening on the species seen; the menu's entry shown while switch 100 is on |
| `config/lights.json` | Flash's switch 55, which grows the player's light until the player leaves the map ([Light a dark map](Light-a-dark-map)) |
| `config/options.json`, `config/dialogue.json` | Studio's options in its order, with the rows Studio has not: the menu's style after the message frame (else before the language), the language, the controls last; its message speeds, its text colors and frames |
| `config/berries.json` | the berry trees' sheets |
| `config/look.json`, `config/quest_banner.json` | Studio's look ([Studio: draw screens as Studio](Studio-Draw-screens-as-Studio)) |
| `project.godot` *Input Map* | Studio's keys, see below |
| `maps/dialogs.csv`, `maps/events.txt`, `studio/scripts/to_translate/` | the events' words, the report, the scripts to write |

**Studio's keys.** Each of Studio's buttons is the action the engine already uses for it, with Studio's keys added (by their place on the keyboard: W A S D are Z Q S D on an AZERTY keyboard) and the reference's joypad button. An action keeps its own keys and buttons.

| Action | Studio's button | Keys added | Joypad added |
|---|---|---|---|
| `ui_accept` | A | C, Space, Enter, numpad Enter | A |
| `ui_cancel` | B (held: run) | X, Backspace, Escape, left Shift | B |
| `ui_focus_next` | X | V, Menu, numpad 3 | X |
| `ui_focus_prev` | Y | B, numpad 1, right Shift | Y |
| `ui_up`, `ui_down`, `ui_left`, `ui_right` | the directions | the arrows, W A S D, numpad 8 2 4 6 | the pad's directions, the left stick |
| `menu` | the map's menu | V, Menu, keypad 3, Escape | X |

## What the tiles carry

The maps import gives the TileSet these custom data layers (see [Set up tiles](Set-up-tiles)); a game's rules may read them too.

| Data | Type | From Studio |
|---|---|---|
| `bush` | bool | passage bit 0x40 |
| `counter` | bool | passage bit 0x80: talking reaches across it |
| `system_tag` | String | every system tag, by name: `wet_sand`, `rapids_left`, `stairs_down`… |
| `covers` | bool | the empty system tag: hides the tags of the layers below |
| `ice` | bool | the ice tag |
| `encounter` | String | the tags wild Pokémon live on: `ice`, `headbutt`, `grass`, `tall_grass`, `cave`, `mountain`, `sand`, `pond`, `puddle`, `ocean`, `under_water`, `snow` |
| `battle_place` | String | the tags a battle's place names, as the reference's: `grass` (grass, tall grass, headbutt), `snow`, `shallow_water` (pond, wet sand, swamps), `desert` (sand), `cave` (cave, mountain), `icy_cave` (ice), `water` (sea, waterfall, rapids, whirlpool) |
| `jump` | Vector2i | the four ledge tags: `(1, 0)`, `(-1, 0)`, `(0, 1)`, `(0, -1)` |
| `water` | bool | the pond, the sea, under water, the four rapids, the waterfall and the whirlpool ([Surf and ride a bike](Surf-and-ride-a-bike)) |
| `water_event` | String | `waterfall`, `whirlpool` |
| `current` | Vector2i | the four rapids: left, down, up, right |
| `no_bike` | bool | tall grass, the swamp border, the deep swamp |
| `swamp` | int | 1 the swamp border, 2 the deep swamp ([Make the player walk](Make-the-player-walk)) |
| `slope` | Vector2i | the Mach Bike tag: down |
| `stairs` | Vector2i | the side stairs, left (417) and right (420); the stairs down (418) and up (419). A step on them goes a speed lower from speed 2 up (`stairs_factor` 0.5, `stairs_slowest` 0.9375) |
| `side_slope` | Vector2i | the side slopes, rising left (415) and right (423) |
| `cracks_to` | Vector2i | the cracked floor: the hole tag's tile; the floor's picture: the hole's picture, the next of the map's tiles in Studio, so that both turn |
| `hole` | bool | the hole tag |
| `arrow` | Vector2i | the Rocket hideout's arrows 432 to 439: left, down, up, right, twice |
| `arrow_turns` | bool | the turning arrows, 436 to 439 |
| `slide_stop` | bool | the stop tag, 401 |
| `rail` | Vector2i | the Acro Bike's rails: `(0, 1)` up and down, `(1, 0)` left and right |
| `hop` | bool | the Acro Bike's hop spot |
| `floor` | int | 1 on a bridge's deck, a rail and its ramps |
| `ramp` | bool | the height tags 2 to 6: where a walker climbs onto a deck |
| `height` | int | the height tags: their height, 1 for heights 0 and 1 |
| `terrain_tag` | int | the terrain tag |
| `encounter_area` | int | the terrain tag, for wild encounters |
| `step_particle` | PackedStringArray | the grass, the tall grass, the sand and the snow (four each, one per way), the wet sand, the pond, the puddle, the waterfall, the whirlpool (four): their particles; Studio's particles 1 and 2 are written as `grass` and `tall_grass` |
| `step_print` | bool | the sand and the snow: their prints are left only by a walker leaving prints |
| `no_bike_particle` | bool | the sand: no prints from the player on a bike |
| `landing_particle` | String | `water_dust` on the pond, the sea and the four rapids; the `dust` of `config/movement.json` elsewhere |
| `particles` | String | `terrain_N` for terrain tag N: the particles Studio gives that terrain, written in `res://particles/terrain_N/` |

An event named `OBJ_INVISIBLE`, or whose name holds `invisible_`, is walked over with nothing shown and starts only faced (`faced`), as a hidden item; the dowsing machine finds it (`gp.search_item()`). An event whose name holds `[particle=off]` or `[sprite=off]` shows no particle of the ground: its walker's `ground_particles` is off ([Show an emotion](Show-an-emotion)). An event whose name holds `[offset_x=N]` or `[offset_y=N]` is drawn that far from its cell, in Studio's screen units (32 a cell): its `Sprite` child moved, its shadow aside with it, its cell, where it blocks and is talked to, the same. One whose name starts with `¤` is drawn over whoever stands on its row. `[alias=name]` in a name lets a script find the event by it ([Write scripts by hand](Studio-Write-scripts-by-hand)). An event whose name holds `[z=N]` stands at that height: from 2 up, its walker's `height` is N, drawn a row over its level's walkers and meeting (blocking, starting) only a walker within 1 of it, as the reference's platforms above a hideout's deck; under 1 it is drawn `below` the walkers, as a door on the floor ([Make the player walk](Make-the-player-walk)). An event whose name holds `[follow=ID]` follows event ID of its map, a step behind it (`follows`, [Add a follower](Add-a-follower)). Only an event whose name holds `[reflection=on]` shows its reflection; the player and its followers always do. Reflections are the reference's: drawn under the tiles, off on a map entered while switch 51 is on (the `reflections` config, [Add life to a map](Add-life-to-a-map)). Variable 9 names the terrain whose particles are read where the ground names none (the `particles` config). A particle's `set_z` becomes its `z_index`, one lower, Studio's ground tiles being at `-1`: the puddle's ripple, left behind, is drawn under them, as in the reference.

Blocked sides are physics polygons: solid tiles on physics layer 1, edges on layer 4.

An event whose name holds `surf_` swims (`swims`: on water only, as the player surfing), one with `[noslide=on]` never slides (`slides` off).

## Studio's switches and variables

An imported game keeps Studio's numbering: switch `n` is the flag `switch_n`, variable `n` the value `variable_n` (see [Set story flags](Set-story-flags)). The configs the imports write name these:

| Config | Field | Studio's |
|---|---|---|
| `battle` | `no_escape_flag`, `no_experience_flag`, `scaled_experience_flag`, `hard_experience_flag`, `no_catch_flag` | `switch_41`, `switch_42`, `switch_50`, `switch_40`, `switch_43` |
| `battle` | `result_flags`: `won`, `lost`, `fled` and `blown_away`, `foe_fled`, `caught` | `switch_37`, `switch_36`, `switch_35`, `switch_34`, `switch_38` |
| `battle` | `return_map_variable`, `return_x_variable`, `return_y_variable` | `variable_47`, `variable_48`, `variable_49` (set by the nurse's common event) |
| `battle` | `defeat_common_event`, `night_condition` | 3, `switch_12` |
| `map` | `transition_value`, `transitions`, `zoom_flag` | `variable_32` (1 the circle, 2 the sweep), `switch_15` (the zoom onto a map no one warps out of): a transfer's own transition, as the script word `to(map, event, transition, …)` sets them |
| `ride` | `surf_on_bump`, `current_turns`, `hole_event`, `hole_warps` | `switch_4` (walking into water surfs), `switch_54` (the rapids turn the player), 8 (falling through a hole), map 7's holes 35 cells down it (the reference's only ones) |
| `ride` | `bike_flags`, `held_flag` | `switch_23` (on the bike), `switch_17` (on the Acro Bike), `switch_76` (held on it): read and set, they are the ride's |
| `map` | `fly_flag`, `dig_flag` | `switch_20` (outside), `switch_21` (inside, warps allowed), set at each arrival; `ride`'s `bike_condition` is `switch_20\|switch_21` |
| `map` | `links_off_flag` | `switch_6`: on as a map is set up, it shows none of its links |
| `map` | `link_overlap` | 3 if Studio's old map links setting (display config) is on, else 0: linked maps share three cells |
| `map` | `fly_event`, `fly_values` | 15 (Fly's flight), `variable_26`, `variable_27`, `variable_28`: the map's number, x and y, as Fly's common event reads them |
| `map` | `way_back_values` | `variable_23`, `variable_24`, `variable_25`: a warp from outside inside keeps the map left's number and the player's cell on it, as the Escape Rope's and Dig's common events read them |
| `battle` | `transition_variable` | `variable_31` (the transition into a battle) |
| `battle` | `background_kept_condition` | `switch_49` (a warp keeps the background an event chose) |
| `battle` | `no_ball_flag` | `switch_45` (a trainer's first Pokémon comes without a ball, as a follower) |
| `battle` | `wild_ally_variable`, `wild_second_ally_variable`, `wild_ally_format` | `variable_36`, `variable_38`, `trainer_%d` (Studio's trainers fighting beside the player in the wild) |
| `nuzlocke` | `on_flag`, `defeat_allowed_flag` | `switch_16` (the Nuzlocke mode on), `switch_46` (a defeat allowed in it) |
| `safari` | `mode_variable`, `mode_number` | `variable_50`, 5: every wild battle a Safari one; set by a visit too, 0 after it |
| `pokedex` | `condition` | `switch_100` |
| `lights` | `flash_flag` | `switch_55` (set by Flash's common event 27) |
| `boxes` | `current_value` | `variable_4` |
| `daytime` | `on_flag`, `moment_flags`, `moment_values` | `switch_10` (the day and night on, the game's own: off, no tone and nothing set), `switch_11` day, `switch_12` night, `switch_13` morning, `switch_14` evening; `variable_17` (0 night, 1 evening, 2 morning, 3 day) |
| the clock | `daytime`'s source, pause and clock | `switch_7` (the player's clock; off, the game's own, a minute each ten seconds), `switch_8` (the time stopped); `variable_10` hour, `variable_11` minute, `variable_13` day of the week, `variable_14` week, `variable_15` month, `variable_16` day of the month, written each minute; a script writing 10 or 11 sets the game's clock. The game's calendar: weeks of 7 days, months of 28, years of 13 months |
| `party` | `chosen_value`, `stored_flag`, `poison_faint_flag` | `variable_43` (the Pokémon chosen), `switch_9` (a Pokémon sent to a box), `switch_77` (poison on the map knocks out) |
| the trainer | its gender | `switch_1` (on: a girl) |

## Import again

Run a command again after changing the Studio project or a script. What it does to each file:

| File | Imported again |
|---|---|
| resources (`res://pokemon/`, `res://items/`…), maps, common events, `data.csv`, `dialogs.csv`, `look.json`, `quest_banner.json`, `berries.json`, `events.txt` | written over |
| `dialogs.csv`, with only some maps named | the other maps' words kept, the maps named written over; `events.txt` still counts every map |
| the TileSet | keeps the tiles of every map, adds the new ones |
| pictures, sounds, fonts copied | copied again only when Studio's file is newer; the look's (fonts, windowskins, interface, battle backgrounds) whenever they differ; the pictures `extras.json` names stay yours |
| `map.json`, `title.json`, `movement.json`, `battle.json`, `nuzlocke.json`, `safari.json`, `ride.json`, `particles.json`, `reflections.json`, `pokedex.json`, `lights.json`, `options.json`, `dialogue.json` | Studio's fields set again; the other fields of the file kept |
| `pokemon.json`, `daytime.json` | left alone once the game has one |
| `bag.json`, `party.json` | left alone once the game has one, but `bag.json` gets `battle_pockets` and `party.json` gets `stored_flag` if they lack them |
| `credits.json`, from `import_data.gd` | written over, the credits `extras.json` gives before Studio's |
| `audio.json`, `boxes.json`, `display.json`, `summary.json`, `weather.json`; `battle.json`'s doll pictures, from `import_data.gd` | only the fields the game's file lacks are added |
| `battle_animations.json` | only the rows each table lacks are added: a row you changed is kept; the rows `extras.json` names under `configs`, `battle_animations` are laid over them |
| `project.godot` *Input Map* | only the keys an action lacks |
| a script you wrote in `res://studio/scripts/` | never touched; its body is copied into the events again |
| a file of `to_translate/` | written again while its function is still `pass` (or `return false`); removed once its script is gone or written |
| `res://studio/extras/` (the extras, below) | never touched; read at each import |

### Keep a change of yours

A map, a resource or a word changed in the file an import wrote is lost at the next import, and nothing says so. Make the change elsewhere, in this order of preference:

1. **In Studio**, whenever Studio can hold it: a price, a catch rate, a line, an event. The next import brings it.
2. **In the extras** ([below](#your-own-content-the-extras)), for what they take: a zone's fields, events added to a map, an event's pages, the fields of the configs listed there, pictures, credits.
3. **In a resource of your own**, for one species, item or move. In the FileSystem dock, duplicate the imported file into a folder no import writes to, change the copy, and register it as the game starts. It replaces the imported one of the same id as a whole: what Studio changes in that one later does not show.

   ```gdscript
   # An autoload of the game, listed after Wildgrass.
   func _ready() -> void:
   	Wildgrass.species.register(load("res://game/species/pikachu.tres") as WgSpecies)
   	Wildgrass.items.register(load("res://game/items/potion.tres") as WgItem)
   ```

   `types`, `moves`, `abilities`, `natures` and `ribbons` have the same `register()`.
4. **In a translation of your own**, for a word: a `.po` with the same key (`msgid "item.potion.name"`), listed in *Project Settings → Localization → Translations* **before** `data.<lang>.translation` and `dialogs.<lang>.translation`: the first file that gives a key wins.

A common event of your own takes a number the project does not use: the import leaves its file. A node put by hand in an imported map is not kept: make it an event scene of the extras.

### Your own content: the extras

Content your game adds of its own to what Studio has, such as a zone's fly point or an event on an imported map, goes in one file you keep, `res://studio/extras/extras.json`. Each import lays it over what it writes from Studio, so a fresh import keeps it:

```json
{
	"version": 1,
	"zones": {
		"zone_2": {"fly_point": "{\"map\": &\"map020\", \"cell\": Vector2i(7, 9)}"}
	},
	"events": {
		"map020": ["res://studio/extras/honey_tree.tscn"]
	},
	"pages": {
		"map007": {"27": "res://studio/extras/ladder.tscn"}
	},
	"configs": {
		"movement": {"stairs_factor": 0.8}
	},
	"pictures": ["res://graphics/battlebacks/back_*.png"],
	"credits": "# My game\n\n## Battle backgrounds\nAnn"
}
```

- **`zones`**: a zone's fields, each value written as Godot writes one in a `.tres` (`var_to_str`). `import_data.gd` sets them on the zone it writes.
- **`events`**: for each map (its dbSymbol), event scenes, each a `WgEvent` saved as a scene of its own. `import_maps.gd` puts them among the map's events, a single map's import too, as the map's own nodes. Give each one a number (`event_id`) none of the map's events has, such as 1000: its local switches are kept by that number.
- **`pages`**: for each map, an event of Studio's by its number, and the event scene whose pages it runs instead of its own. Its place, name and number stay Studio's.
- **`configs`**: for each config the import adds Studio's values to (`movement`, `battle`, `nuzlocke`, `safari`, `ride`, `particles`, `reflections`, `lights`, `pokedex`, `options`, `dialogue`, `look`), the fields your game sets itself, such as how much stairs slow a step, or its own message frames and [message kits](Studio-Draw-screens-as-Studio#message-kits); for `battle_animations`, the rows of each of its tables ([Animate moves in battle](Animate-moves-in-battle)).
- **`pictures`**: the pictures of your own that `import_maps.gd` would copy Studio's over: windowskins, interface, battle backgrounds, characters, the events' pictures, panoramas and fogs. Each is a path, `*` standing for any characters. A file you have there stays as it is; one you do not have is copied from Studio.
- **`credits`**: your game's credits, written as [Studio's are](Set-up-the-title-screen#the-credits-config), which roll before Studio's. `import_data.gd` writes them.
- Each event added carries the metadata `import_extra`, so a tool comparing your game with Studio's data can leave it out.

The import notes what it leaves out among its problems: a zone the project has not, a field a zone has not or a value of another type, an event scene that is none, a number already taken, another `version`, a section it does not know (`extras: no section species; left out`), a config it lays nothing over (`bag`, `title`…: only those listed above).

## A Studio project read in place

When the Godot project is itself a Studio project (Studio's folders and `project.godot` side by side), the layer installs as the engine starts and gives it, while it runs, what the data command would have written:

- **Configs** from `Data/configs/*.json`, each the source of an engine config: `display`, `language`, `save`, `options`, `dialogue`, `bag`, `boxes`, `title`, `pokemon`, `party`, `summary`, `look`, `quest_banner`, `pokedex`, `audio`, `berries`, `daytime`, `battle`, `movement` (see [Configure the engine](Configure-the-engine)).
- **Data** from `Data/Studio/`: items, quests, species, types, moves, abilities, natures, ribbons, Pokédexes, wild groups, zones and world maps, trainers, read when first asked for.
- **Texts** from `Data/Text/Dialogs/*.csv`, in the language shown; `{text:file:line}` in any text says line `line` of file `file`; Studio's text codes (`[VAR PKNICK(0000)]`, `[WAIT n]`…) become the engine's. Most of the engine's `wg.*` keys are said with Studio's own lines; the others are the game's to give. In those lines, Studio's French article codes before a name (`[VAR 1401(0002)][VAR ITEM2(0002)]`) become the name's article: give the `wg.article.*` words and your items' genders (see [Articles](Translate-your-game#articles)); a name with no gender says none, as Studio does. The game's own dialogs say none either. Studio's French lines write the article before a Pokémon's name by hand ("Le [VAR PKNICK(0000)] sauvage"): it is said as written.
- **Keys** added to the input map, as above. Studio's gender switch (switch 1) is the trainer's gender.
- **The script context**: *wildgrass/events/script_context* is set to Studio's, unless the game set its own.
- **Hooks** ([every one](Hook-into-the-engine#the-studio-modules-handlers)), among them: `text_tokens` turns Studio's codes in any text into the engine's; `path_cost` makes a path found by an event cost what Studio's paths cost through a cell, by its `system_tag` (`road` 2, `sand` 4, `swamp_border` 20, `deep_swamp` 30, `grass` 20, `mach_bike` 1000); `battle_player_picture` gives the player's picture in battle as Studio's, read as each battle plays: actor 1's battler in `Data/Actors.rxdata`, else the appearance set a script last gave the player, else the config's, else `dp_back_03`, each in `graphics/battlers/`.

The maps are imported all the same, with `import_maps.gd`, and the screens pointed to by hand. In the editor, the module keeps `Data/Text/Dialogs/*.csv` as files (*Keep File*), not as Godot translations.

The setting *wildgrass/studio/enabled* decides when the layer installs:

| Value | The layer installs |
|---|---|
| `auto` (default) | when `project.studio` is in the folder of *wildgrass/paths/studio* |
| `on` | always |
| `off` | never: the game reads only its own files, even beside a `project.studio` |

| Setting | Default | Meaning |
|---|---|---|
| *wildgrass/paths/studio* | `res://` | the Studio project's root, where `project.studio` is |
| *wildgrass/paths/data* | `res://Data/` | its `Data` folder |
| *wildgrass/services/studio* | empty | a script extending `WgStudioService`, to replace the layer |

**The `studio` config** (`res://config/studio.json`, a `WgStudioConfig`) has one field, `columns`: the column of Studio's text files for a Godot locale, where the two differ.

```json
{ "columns": { "ja": "kana" } }
```

The import reads it too: with this config, the translation files it writes (`maps/dialogs.csv`, `locale/data.csv`) have a `ja` column with Studio's `kana` words. Without it, Studio's `kana` column is left out, since Godot knows no language by that code. A kanji Studio writes with its reading, `{相手|あいて}`, is said by the reading: あいて.

## The layer in code

`Wildgrass.module(&"studio")` is the module; its `service` is the `WgStudioService`, null when the module did not start.

```gdscript
var studio := Wildgrass.module(&"studio")
if studio != null and studio.is_installed():
    var layer := studio.get(&"service") as WgStudioService
    print(layer.config_file("infos_config").get("gameTitle", ""))
```

| Call on `WgStudioService` | Does |
|---|---|
| `is_project()` | true if the layer should install, as *wildgrass/studio/enabled* says |
| `installed` | true once installed |
| `config_file(name)` | `Data/configs/<name>.json` as a Dictionary, `{}` if missing |
| `texts.line(file, line)`, `texts.file_lines(file)`, `texts.cells(file, line)` | Studio's text files, in the language shown, each language's cell |
| `install(services)`, `uninstall()` | done by the engine; `uninstall()` takes back the translations, keys, script context and gender switch it added; the configs, data sources and hooks stay until the services are built again |

## See also

- [Studio: what runs](Studio-What-runs): what the engine runs of a Studio project, and what it reports.
- [Studio: write scripts by hand](Studio-Write-scripts-by-hand): the events' scripts in GDScript.
- [Studio: draw screens as Studio](Studio-Draw-screens-as-Studio): Studio's message box, menu and screens.
- [Configure the engine](Configure-the-engine): configs, and which file wins.
- [Add a map](Add-a-map): what an imported map is made of.
