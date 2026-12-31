This page covers the scripts of a Studio project's events: the files the import leaves you to write, how to write them in GDScript with Studio's words, every word Studio's script context gives, and how they reach the events.

> **Example:** a fisherman's event runs a Ruby script that counts the player's Old Rods into variable `TMP1`. The import leaves you a file quoting that Ruby; you write its two lines in GDScript, move the file up a folder and import the maps again: the fisherman's script runs.

## Principle

A Studio project writes some of its events in Ruby: a script command, a script condition, a script step of a move route. **The engine translates no Ruby.** You write each piece once, by hand, in GDScript, with Studio's own names (`gv`, `gs`, `ge`, `$bag` as `bag`…): the module's script context gives them, on the engine's services.

- Each different piece of Ruby is **one file**, `res://studio/scripts/<hash>.gd`, its name a hash of the Ruby. You never work it out: the maps import writes every file still to write into `res://studio/scripts/to_translate/`, the Ruby quoted at its top.
- A file is a real GDScript file extending Studio's context, so Godot's editor completes and checks it. It holds `func run() -> void:` (a script, a route's step) or `func check():` (a condition; `func check() -> bool:` is taken too, for a project that wants typed functions).
- **The import copies the function's body into the event.** Editing a file changes nothing until the maps are imported again.
- Until its file is written, a script is kept as it is and does nothing; the game says which file to write when it meets it (see [Check it](#check-it)).

Rules the import follows when it takes a body:

- Only the body of `run()` (or `check()`) is taken: a helper function or a variable of the file outside it is lost.
- The body's lines are indented with **tabs**; the first line that is not ends the body.
- `check()` is **one** `return` of a true-or-false expression.
- A file in `studio/scripts/` that has no such function is a problem the import prints.

## Where things go

| What | Where | Format |
|---|---|---|
| A script written | `res://studio/scripts/<hash>.gd` | GDScript, extending `res://addons/wildgrass/studio/studio_script_context.gd` |
| A script to write | `res://studio/scripts/to_translate/<hash>.gd` | the same, its body `pass` (`return false` for a condition) |
| Studio's script context | `res://addons/wildgrass/studio/studio_script_context.gd` | named in *wildgrass/events/script_context* |
| How many are left | `res://maps/events.txt`, its last line | text |

## Steps

1. **Name Studio's context.** In *Project Settings*, *wildgrass/events/script_context* is `res://addons/wildgrass/studio/studio_script_context.gd` (a Studio project read in place gets it by itself): the events' scripts run with Studio's words.
2. **Import the maps** ([Studio: import a project](Studio-Import-a-project)). It ends saying how many scripts wait in `to_translate/`.
3. **Open a file to write.** In the FileSystem dock, open `res://studio/scripts/to_translate/` and a file in it:

   ```gdscript
   extends "res://addons/wildgrass/studio/studio_script_context.gd"
   # Studio's script, in Ruby, to write in GDScript below with Studio's
   # words; then move this file up a folder.
   #
   #   gv[<module>::Var::TMP1] = $bag.item_quantity(:old_rod)
   #   set_self_switch(true, 'A') if gs[<module>::Sw::Pokedex]


   func run() -> void:
   	pass
   ```

4. **Write its body** with the words below and the rules of [From Ruby to GDScript](#from-ruby-to-gdscript):

   ```gdscript
   func run() -> void:
   	set_gv(Var.TMP1, bag.item_quantity(&"old_rod"))
   	if gs(Sw.Pokedex):
   		set_self_switch(true, "A")
   ```

   A condition returns its answer:

   ```gdscript
   func check() -> bool:
   	return gv(Var.TMP1) > 0 and not gs(Sw.BT_NoEscape)
   ```

   Keep the Ruby comment: it says what the file is. Add a line crediting the Ruby's authors if you know them.
5. **Move the file up a folder**, into `res://studio/scripts/`, its name unchanged (drag it in the FileSystem dock).
6. **Import the maps again.** The body goes into every event, condition and route that runs that Ruby. A file of `to_translate/` that nobody wrote in is written again at each import; one whose Ruby is gone from the project is removed.

## Studio's words

The context extends the engine's own (`WgScriptContext`, see [Write an event script](Write-an-event-script)): its words (`say`, `ask`, `wait`, `transfer`, `memory`, `this`, `engine`…) work too. A word the engine cannot do yet logs `not handled yet: …` once and goes on.

**Variables, switches, local switches.** Studio's variable `n` is the story value `variable_n`, its switch `n` the flag `switch_n`.

| Word | Does |
|---|---|
| `gv(n)`, `set_gv(n, value)` | variable `n`; 0 if never set |
| `gs(n)`, `set_gs(n, on)` | switch `n` |
| `Var.<Name>`, `Sw.<Name>` | Studio's names of its variables and switches: `Var.TMP5` is 30, `Sw.Gender` is 1 |
| `SystemTags.<Name>` | Studio's system tags: `SystemTags.TGrass` is 389 |
| `set_self_switch(on, letter, event_id := 0, map_id := 0)`, `get_self_switch(letter, event_id := 0, map_id := 0)` | local switch `letter` of an event (0: this one) of the map numbered `map_id` (0: the map the list started on) |
| `get_local_variable(name)`, `get_local_variable(name, operation, value)`, `get_local_variable(event_id, name, …)`, `get_local_variable(map_id, event_id, name, …)`, `set_local_variable(value, name, event_id := 0, map_id := 0)` | an event's own variable, 0 until set, saved with the game; `operation` first changes it: `&"set"`, `&"del"`, `&"add"`, `&"sub"`, `&"mul"`, `&"div"` (whole numbers round down), `&"mod"`, `&"count"`, `&"uncount"`, and Ruby's `&"toggle"`, `&"and"`, `&"or"`, `&"xor"` (only false and nil are false: 0 is true); it returns what it holds after, true and false as set |

**Characters.** `gp` is the player, `ge()` this event, `ge(n)` event `n` of the map, `get_character(n)` (-1 the player, 0 this event); null if there is none. Both take the alias an event's name gives it too: `get_character(&"rival")` is the event named `[alias=rival]…`. An event looked up by its name (`$game_map.events.values.find { |e| e&.event&.name == "§ Computer" }`) is `event_titled("§ Computer")`: the import keeps each event's name as its `title`.

| Word on a character | Does |
|---|---|
| `x`, `y`, `direction` (2, 4, 6, 8), `z` | its cell from the map's origin, its facing (set at once), its height (1 on the ground; under 1 drawn `below`, from 2 raised: `height`, [Set up tiles](Set-up-tiles)) |
| `moveto(x, y)` | put on that cell at once |
| `move_random_within_zone(lx, rx, ty, dy)`, `move_random_within_systemtag(tag)` | a step at random within columns `lx`–`rx` and rows `ty`–`dy`, or onto cells of that system tag |
| `find_path({"to": [x, y]})`, `stop_path()` | finds its way to a cell (or a character) and walks it; `radius`, `tries`, `running` as options; `type: :Character_Reject` flees the character `to` until farther than `radius`; `type: :Border` goes to the map's side `to` (`:north`, `:south`, `:east`, `:west`), `radius` cells inside it |
| `look_to(target)` | turns toward event `target` of the map shown, or toward a character, along the longer gap |
| `animate_from_charset(lines, duration, options)`, `cancel_charset_animation()`, `wait_charset_animation()` | plays rows of its sheet (0 down, 1 left, 2 right, 3 up) over `duration` ticks (60 a second); options `reverse`, `repeat`, `last_frame_delay`, `reset_at_end` |
| `emotion(type, wait := 34, params := {})` | an emotion over it (`res://particles/<type>.tres`) |
| `set_follower(other)`, `reset_follower()` | `other` follows it a step behind; its followers let go. The player's line walks behind the one it leads |
| `follower` | who follows it: the one it leads, else the line's follower behind it; null if none |
| `move_toward_player()` | a step toward the player along the longer way, either at random when they are as long |
| `return_to_previous_state()` | after saving or a skill used, the player stands as before, facing the way it faced; else nothing: the player's look already follows its ride, its surfing or its walk |
| `set_appearance_set(base)` | the player's sheets from now: `<base>_m_walk`, `<base>_m_run`, `<base>_f_walk`, `<base>_f_run`; `_surf` while it surfs, `_cycle_roll` and `_cycle_stop` on a bike moving and standing, `_cycle_roll_to_wheel` and `_cycle_wheel` for the Acro Bike's wheelie ([Surf and ride a bike](Surf-and-ride-a-bike)); `_swamp`, `_swamp_run` and `_deep_swamp_sinking` in a swamp ([Make the player walk](Make-the-player-walk)); `_rockclimb_up` and `_rockclimb_down` climbing; `_fish` and `_surf_fish` fishing; `_misc2` watering berries |
| `enter_in_giving_pokemon_state()`, `enter_in_taking_pokemon_state()` | the player hands its Pokémon over at a counter, or takes them back |
| `enter_in_saving_state()`, `enter_in_using_skill_state()` | the player on its Pokémon centre sheet, facing up (saving) or right (a skill), its four drawings each 12 frames, the last kept until `return_to_previous_state()` |
| `enter_in_watering_berries_state()`, `leave_watering_berries_state()` | the player's look holds its `_misc2` sheet, then lets it go |
| `enter_in_running_state()` | nothing: the player runs by its run action |
| `offset_screen_x`, `offset_screen_y`, `offset_shadow_screen_x`, `offset_shadow_screen_y`, `shadow_disabled`, `front_system_tag`, `system_tag`, `terrain_tag` | where it shows from its cell, its shadow, the system tag of the cell it faces, the system and terrain tags of its own cell (0: none) |
| `opacity` | how much it shows, 0 to 255, until its page is set again |
| `surfing()`, `set_surfing()`, `enter_in_surfing_state()`, `leave_surfing_state()` | the player surfs: `gp.enter_in_surfing_state()` takes it onto the water ahead, its step included; `set_surfing()` makes another character swim, and on the player does nothing; `leave_surfing_state()` does nothing, surfing ends once the player stands on land |
| `enter_in_climbing_up_state()`, `enter_in_climbing_down_state()`, `leave_climbing_state()` | the player climbs a rocky wall: its look holds `climb_up` or `climb_down`, its steps at the reference's speed 5 (15 cells a second), on its bike too; left, its walk's or ride's again. The shadow stays as the script sets it with `shadow_disabled` ([Change the player look](Change-the-player-look)) |
| `move_forward()` | a step the way it faces; nothing while it moves |
| `move_down(turn_enabled := true)`, `move_left`, `move_right`, `move_up`; `move_lower_left()`, `move_lower_right()`, `move_upper_left()`, `move_upper_right()`, `move_random()`, `move_away_from_player()`, `move_backward()`; `jump(x_plus, y_plus)` | a move route's step of that name, at once, passed over when blocked; with `turn_enabled` false, a step as it faces, without turning |
| `turn_down()`, `turn_left()`, `turn_right()`, `turn_up()`, `turn_right_90()`, `turn_left_90()`, `turn_180()`, `turn_right_or_left_90()`, `turn_random()`, `turn_toward_player()`, `turn_away_from_player()`, `turn_toward_character(character)` | a move route's turn of that name; none while its direction is fixed |
| `through`, `lock()`, `unlock()`, `locked()` (`lock?`) | it goes through walls and characters, read or set; an event faces the player and keeps still, then turns back (the player is never locked) |
| `front_tile()`, `front_tile_event()`, `front_tile_event_id()`, `look_this_event()` | the cell it faces, `[x, y]`; the event there at its level (null, 0 if none); turned toward the event the main list runs for |
| `cycling()`, `enter_in_cycling_state()`, `enter_in_acro_bike_state()`, `leave_cycling_state()`, `leave_acro_bike_state()` | the player rides a bike (the Acro Bike too), gets on one, gets off it; off is refused while held on it; on another character, nothing |
| `await to(map, event, transition, offset_x, offset_y, direction)` | the player to event `event` (its number, or its name) of the map Studio numbers `map`, one cell below it unless the offsets say otherwise, facing `direction` (2, 4, 6, 8; 0 as it faces), with no transition: `transition` 1 the circle, 2 the sweep (variable 32), -1 the zoom onto a map no one warps out of (switch 15). An event the map lacks: its first cell, logged |
| `await falling_hole_warp()` | the player down the holes of the map shown (the `ride` config's `hole_warps`), waiting until it is there |
| `player_move_on_cracked_floor_update()` | the player treads where it landed: a cracked floor turns, a hole lets it fall again |
| `enter_in_walking_state()` | the player on foot, walking: no more running, off its bike (refused while held on it); surfing goes on; on another character, nothing |
| `fly_reset_attributes()` | before flying or an Escape Rope: the player back on the ground, no more held on its bike, which it keeps; surfing ends at once, back on the bike ridden before it (`Wildgrass.ride.take_off()`) |
| `enter_in_fishing_state()`, `leave_fishing_state()` | the player fishes: its look holds `fish` (`surf_fish` while it surfs), its drawings 0 to 3 a step each 6 frames, the last kept; on foot, off its bike, 8 units lower (`offset_screen_y`). Left: 3 to 0, then its walk's or surf's again, at its cell ([Change the player look](Change-the-player-look)) |

The same moves on this event (or, in a route's step, on the character moving): `moveto`, `move_random_within_zone`, `move_random_within_systemtag`, `find_path`, `stop_path`, `animate_from_charset`.

| Word | Does |
|---|---|
| `wait_for_player()`, `attendre_joueur()` | the list waits for the player's route or path: `wait_event(0)` |
| `wait_event(event_id := -1)`, `wait_character_move_completion(event_id := -1)`, `wait_charset_animation(event_id := -1)` | once the script ends, the list waits for that character's route or path, or its sheet animation (0 the player; none: this event) |
| `emotion(type, char_id := 0, wait := 34, params := {})`, `emotion_on_multiple_npc(type, chars_id, wait, params)` | an emotion over a character (-1 the player, 0 this event), then the list waits `wait` ticks; `params`: `ox_offset`, `oy_offset` |
| `delete_this_event_forever()`, `delete_event_forever(event_id)`, `delete_event(event_id)` | the event gone for good, even when its map is built again |
| `player_spotted(reach)`, `trainer_spotted(reach)` | this event sees the player within `reach` cells ahead, nothing between them; `trainer_spotted` never with no Pokémon able to fight in the party |
| `player_spotted_rect(reach, side)`, `trainer_spotted_rect(reach, side)` | the same in a band `side` cells wide each side; then common event 2 starts (`trainer_spotted_rect` as `trainer_spotted`) |
| `player_spotted_directional({"up": 3, "down": 4})` | the reach of this event's facing; none of these `_spotted` words sees the player in the Safari (variable 50 at 5), and one that sees it turns switch 52 (running) off |
| `detect_player(reach, direction)`, `detect_player_rect(across, along)`, `detect_player_circle(distance_squared)` | the player on a line, in a rectangle, in a circle around this event; while switch 75 is on (`Env_Detection`), none of these words sees the player |
| `event_calling(common, event_id)` | event `event_id` starts by calling common event `common`, past its comments and its switches and variables set |
| `trigger_event_in(minutes, letter, event_id := 0, map_id := 0)`, `timed_event_remaining_time(event_id := 0, map_id := 0)`, `current_time()` | local switch `letter` of an event (0: this one) of the map numbered `map_id` off now, on once `minutes` of Studio's clock passed, the player on that map; the minutes left (0: none); Studio's clock in minutes |
| `await honey_tree_event(id)` | the reference's honey tree `id` (0 to 20): a Pokémon there says `wg.honey_tree.slathered` and, six hours after the honey, comes out for a wild battle once the script ends; else (`wg.honey_tree.sweet_scent` first with none there) a player with Honey is asked `wg.honey_tree.slather`, and yes slathers the tree with one ([Add wild Pokémon](Add-wild-Pokemon#honey-trees)). Its three words have no Studio line: give them in your translations |
| `force_update_tone()` | the hour's tone shown at once; with switch 7, the player's clock read again into variables 10 to 16 (see the clock in [Import a project](Studio-Import-a-project)) |
| `front_event_calling(common)` | the same for the event the player faces, at its height; a list running for no event (a common event the party menu started) then runs for that one: `ge()` is it, its local switches its own |

**Items and berries.** An item is named by its id (`&"potion"`) or by Studio's number.

| Word | Does |
|---|---|
| `pick_item(id, count := 1, no_delete := false)` | an item found on the ground; this event gone for good unless `no_delete` |
| `give_item(id, count := 1)` | an item given, this event staying, a key item shown with its message; false if it did not fit |
| `add_item(id, no_delete := false, options := {})` | Studio's message said and the item given, a key item shown while it is ([Give or take an item](Give-or-take-an-item)); `options`: `text_id` (4), `no_space_text_id` (7), `color` (11), `count` (1) |
| `item_name(id)` | the item's name in the language shown |
| `bag.add_item(id, count := 1)`, `bag.remove_item(id, count := 999)` | silently; 999 takes them all |
| `bag.contain_item(id, quantity := 1)`, `bag.has_item(id, quantity := 1)`, `bag.item_quantity(id)`, `bag.item_id(id)` | what the bag holds; an item's id from Studio's number |
| `bag.locked` | the menu's Bag hidden while true |
| `bag.store_item(id, count := 1)`, `bag.drop_item(id, count := 999)`, `bag.empty()` | `add_item` and `remove_item` by their other names; whether the bag holds nothing (or is locked) |
| `bag.get_order(socket)`, `bag.reset_order(socket)` (`sort_ids`), `bag.sort_alpha(socket, reverse := false)` | the items of Studio's pocket `socket` (its number, 8 or `:favorites` the favourites); sorted by position or by name, then given (`reverse`: Z to A) |
| `bag.shortcuts()` (`get_shortcuts`), `bag.last_battle_item_db_symbol`, `bag.last_battle_item()` | the items on the up, left, down and right keys, `:__undef__` where none is; the last item used in a battle, read or set |
| `pokedex.mark_seen(id, form := 0, forced := false)` | a species seen; unless forced, only while switch 100 is on and for a species of the Pokédex shown (any with switch 99) |
| `pokedex.variant`, `pokedex.seen_variants`, `pokedex.delete_seen_variant(id)` | the Pokédex shown (set it to show and give one), the player's, one taken |
| `pokedex.creature_caught(id, form := -1)` | whether that species was caught; with a form, that form |
| `pokedex.creature_caught_count(id)`, `pokedex.set_creature_caught_count(id, count)` | how many of that species were caught; set it |
| `pokedex.pokemon_seen()` | the species seen, in every Pokédex |
| `pokedex.enable()`, `disable()`, `enabled()`; `pokedex.national`, `pokedex.national = on` | the Pokédex on or off (switch 100); every species open and the national Pokédex shown (switch 99), set off to take it back |
| `pokedex.mark_captured(id, form := 0)`, `unmark_captured(id, form := -1)`, `unmark_seen(id, form := -1)`, `creature_unlocked(id)` | a species caught when open to the Pokédex shown; a form or every form taken back; whether a species is open |
| `pokedex.has_seen(id, form := -1)`, `has_captured(id, form := -1)`, `form_seen(id)` (`get_forms`), `form_caught(id)`, `pokemon_captured()` | seen or caught, a form or any; the forms as bits (forms 0 and 2: 5); the species caught in every Pokédex |
| `pokedex.creature_fought(id)`, `set_creature_fought(id, count)`, `increase_creature_fought(id)` (`pokemon_fought_inc`), `increase_creature_caught_count(id)` (`pokemon_captured_inc`) | how many of a species were defeated; counted only while the Pokédex is on |
| `pokedex.variant_creature_seen(dex := "")`, `variant_creature_caught(dex := "")` | a Pokédex's species seen or caught, the one shown with none |
| `await show_pokemon(id, form := 0)`, `await show_pokemon(pokemon)` | a species' Pokédex page alone, by symbol or national number, or a Pokémon's with its form and gender; the script waiting until it closes, then two frames. Its keys: the cry (a species seen) and quit |
| `init_berry(map_id, event_id, berry, stage := 4)`, `plant_berry(event_id, berry)`, `take_berries(event_id := 0)` | a berry tree set, planted, picked |
| `berry_here(event_id := 0)`, `berry_stage(event_id := 0)`, `berry_number(event_id := 0)`, `berry_tag(event_id := 0)`, `choose_berry()` | what grows there; the bag opened on its berries (-1: none chosen) |

**Pokémon and the party.**

| Word | Does |
|---|---|
| `add_pokemon(pokemon_or_id, level := 5, shiny := false)` | a Pokémon to the party, else a box; `shiny`: true always, 0 never, `n` one chance in `n` |
| `add_specific_pokemon(hash)`, `pokemon_from_hash(hash)` | one made from Studio's hash (`id`, `level`, `shiny`, `form`, `given_name`, `nature`, `item`, `ability`, `loyalty`, `trainer_id`, `trainer_name`, `captured_at` in seconds, `captured_level`, `captured_in` a zone's number in Studio, `egg_in` the same, `egg_at` in seconds, `memo_text` `[28, 31]` an egg received or `[28, 29]` found, `rareness` its own catch rate, `force_pokerus`, `pokerus_cured` (or `force_pokerus_cured`), `strain`, `no_pokerus`…) |
| `add_rename_pokemon(pokemon_or_id, level := 5, shiny := false, letters := 12)` | added, then its nickname asked |
| `store_pokemon(pokemon_or_id, level := 5, shiny := false)` | to a box even with room in the party, the stored switch set; null if the boxes are full |
| `withdraw_pokemon(id, counter := 1)` (`retirer_pokemon`), `withdraw_pokemon_at(index)` (`retirer_pokemon_index`) | the first `counter` Pokémon of a species (a symbol or Studio's number) taken out of the party; the one at `index` (-1 the last), given, null if none |
| `set_player_back(picture_name)` | the player's picture from behind in the next battles, `graphics/battlers/<picture_name>.png`; null, the one the project gives again |
| `add_egg(id, how := &"received")` | an egg of a species, of Studio's hash or of a Pokémon given: it holds nothing and hatches after its form's steps; received or `&"found"` here and now, as its summary's memo says; where `add_pokemon` sends one |
| `await rename_pokemon(index_or_pokemon, letters := 12)` | the nickname of the party's Pokémon at an index, or of one given, asked on the naming screen |
| `await give_level(index, levels, {force_evolution = true})`, `await give_exp(index, amount, …)`, `give_level_all(levels, …)`, `give_exp_all(amount, …)` | the party's Pokémon grows as with a Rare Candy (its stats shown), or gains experience; then evolves, the player unable to cancel with `force_evolution`; an egg or one at the level limit stays as it is |
| `pokemon_hidden_power(index_or_pokemon)` | its Hidden Power's type, read from its IVs as the reference reads them |
| `await receive_pokemon_sequence(pokemon_or_id, level := 5, shiny := false)` | added, then Studio's `receivedCreature` jingle, "received" (8999:15), its nickname asked until confirmed (8999:16, 17), the box it went to (8999:18); the import keeps these lines for a script that says it |
| `cry_pokemon(id, options := {})` | its cry; `volume`, `tempo`, `form` |
| `call_party_menu(id_var := 43, shown := null, mode := &"map", extend_data := null)` | the party screen: `&"map"` chooses one into variable `id_var`; `&"select"` chooses a team into `game_temp`; `&"absofusion"`, `extend_data` `[&"kyurem", [&"zekrom", &"reshiram"]]`, fuses one into the first; `&"separate"`, `extend_data` `&"kyurem"`, separates it; `&"item"` uses and `&"hold"` gives the item `extend_data` (an id or Studio's number) to the one chosen; any other mode opens it as the menu; `shown`, an array of 1 to 6 Pokémon, is shown in place of the party by `&"map"`, `&"select"`, `&"item"` and `&"hold"` |
| `switch_player(from, to, options := {})`, `switch_player_safe(to, options := {})`, `steal_pokemon(indexes, id := null, no_save := false)`, `retrieve_stolen_pokemon(id := null)`, `empty_and_save_bag(id := null)` / `retrieve_saved_bag(id := null)` and the same for `party`, `trainer`, `pokedex`, `money`, `appearance` | the protagonists' parts set aside and taken back, the PC shared; the one played is variable 51 (see [Switch protagonists](Switch-protagonists)) |
| `play_movie(filename, aliased := false, skip_delay := INF)` | the video `filename`, its path from the Studio project's folder, on the `video` screen; `aliased`: drawn without smoothing; `skip_delay`: seconds before a key stops it, never by default; `await` it to wait until it ends. Godot plays `.ogv` only (see [Play a video](Play-a-video)) |
| `start_pc()` | the PC: its box screen, or what the player picks if your game keeps items there (see [Use the PC](Use-the-PC)), its sounds `pcStart` and `pcShutdown`; `await` it to wait until it closes |
| `open_pokemon_storage_system()` | the same screen without `pcStart` (`GamePlay.open_pokemon_storage_system`) |
| `storage.any_pokemon_alive()` | a Pokémon of the boxes or the battle boxes can fight (`$storage.any_pokemon_alive?`) |
| `storage.any_pokemon(test)` | `test` holds for a Pokémon of the boxes, each as Studio sees it; the battle boxes not looked at (`$storage.any_pokemon?`) |
| `storage.store(pokemon)`, `storage.current_box`, `storage.current_battle_box`, `storage.box_count()` (`max_box`) | a Pokémon stored in the first free place; the box and battle box shown, read or set; how many boxes |
| `storage.get_box_content(i)` (`get_box`), `get_box_name(i)`, `set_box_name(i, name)`, `get_box_theme(i)`, `set_box_theme(i, n)` | a box's places (null where empty), name and wallpaper; an index past the boxes wraps around |
| `storage.info(slot)`, `slot_contain_pokemon(slot)`, `remove_pokemon_at(slot)` (`remove`), `store_pokemon_at(pokemon, slot)` | a place of the current box read, emptied, or filled when empty (false on a taken one) |
| `storage.count_pokemon(include_dead := true)`, `each_pokemon(block)`, `add_box(name)`, `delete_box(i)` | the boxes' Pokémon counted or gone through; a box added; an empty one removed, never the last |
| `await world_map(mode := &"view", id := -1)`, `carte_du_monde(…)` | the town map (see [Name places](Name-places)), on world map `id`, its number in Studio, else the player's; the script waits until it closes; Fly's mode (`"fly"`, or any text of three letters) opens it in mode `fly` and flies to the zone chosen by common event 15 |
| `await mining_game(wanted := null, music := "audio/bgm/mining_game", options := {})` | the mining game ([Set up the mining game](Set-up-the-mining-game)): without the Explorer Kit, file 9005's wall's words (a rock's when the event's name holds `miningrock`); with it, the question, a game of `wanted` (none, a number of items, or their ids), then the event erased for good unless `{"delete_after": false}` (in `music`'s place or after it) |
| `mining.first_time`, `dynamite_unlocked`, `hard_mode`, `nb_game_launched`, `nb_game_success`, `nb_game_failed`, `nb_items_dug`, `nb_pickaxe_hit`, `nb_mace_hit`, `nb_dynamite_hit` | the mining game's record and modes (`PFM.game_state.mining_game`), read and set |
| `await puzzle_alpha(id := 1, switch := 97)` | the ruins' picture puzzle ([Set up a picture puzzle](Set-up-a-picture-puzzle)) on the interface picture `puzzle_ruines <id>`: switch `switch` off, then on once the puzzle is won; the script waits until it closes |
| `await casino(kind := &"voltorb_flip", speed := 2)` | the casino: nothing while the coin case, variable 41, is empty; `&"slotmachine"` the slot machine ([Set up a slot machine](Set-up-a-slot-machine)) on it, its reels turning `speed` pixels a frame, `&"voltorb_flip"` Voltorb Flip ([Set up Voltorb Flip](Set-up-Voltorb-Flip)) on it; the script waiting until it closes, then 2 frames; another kind nothing |
| `await hall_of_fame(music := "audio/bgm/Hall-of-Fame", mode := &"league")`, `await open_hall_of_fame(…)` | the Hall of Fame ([Enter the Hall of Fame](Enter-the-Hall-of-Fame)): a victory won as `mode` (`&"league"`, `&"title_defense"`) registered and shown to `music` (the reference's by default, `""` the music playing kept); the script waiting until it closes, then 2 frames |
| `await open_mystery_gift()`, `await mystery_gift()` | the mystery gifts' menu ([Give mystery gifts](Give-mystery-gifts)); the script waits until the player leaves it |
| `env.set_worldmap_position(x, y, id := null)`, `env.reset_worldmap_position()` | the player's cell on the world map, and its world map if given, until the next warp; given back (`$env`) |
| `env.add_worldmap_custom_icon(name, id, x, y, ox := &"center", oy := &"center")`, `env.remove_worldmap_custom_icon(name, id, x, y)` | a script's marker, picture `name` of `interface/worldmap/icons/`, on cell (x, y) of world map `id`; every marker `name` taken off that cell |
| `env.building()`, `env.grass()`; `env.tall_grass()`, `very_tall_grass()`, `cave()`, `mount()`, `sand()`, `pond()`, `sea()`, `under_water()`, `ice()`, `snow()`; `env.get_zone_type(ice_prio := false)`, `env.convert_zone_type(tag)`, `env.can_fish()` | inside (switch 20 off, no tag) or outside with no tag; the system tag under the player; the ground as a number (1 tall grass to 10 ice, 0 any other); a pond or the sea faced |
| `env.day()`, `env.night()`, `env.morning()`, `env.sunset()` | the moment of the day, switches 11 to 14 |
| `env.apply_weather(id, duration := null)`; `env.current_weather()`, `env.current_weather_db_symbol()`; `env.rain()`, `hardrain()`, `global_rain()`, `sunny()`, `hardsun()`, `global_sunny()`, `strong_winds()`, `sandstorm()`, `hail()`, `snowing()`, `global_snowing()`, `fog()`, `normal()` | puts the reference's weather on by number (0 none to 9 snow) or name, at the weather's power, its hail as `snow`, its snow as the game's first weather of the `snow` category (none: its hail), its harsh sun and heavy rain as sun and rain, an unknown one as none, a battle's `duration` left out; the weather shown by the reference's number, name and questions, one of the `snow` category read as its snow, another `snow` as its hail, a storm as its rain |
| `env.current_zone()` (`get_current_zone`), `env.visited_zone(zone)`, `env.visited_worldmap(n)` | Studio's number of the player's zone, -1 if none; a zone (its number or itself) or a world map the player entered |
| `actors.at(i)`, `actors.size()`, `actors.empty()`, `actors.all()`, `actors.any(test)`, `actors.find(test)`, `actors.index(test)`, `actors.count(test)` | the party, each Pokémon as Studio sees it |
| on such a Pokémon: `id`, `db_symbol`, `form`, `level`, `loyalty`, `shiny`, `hp`, `max_hp`, `name`, `given_name`, `egg()`, `dead()`, `cure()`, `pokemon` | its number, species, values; true while an egg, while it cannot fight; its status ended; the engine's Pokémon |
| on such a Pokémon: `character_name` | its sheet among the game's characters, for `set_appearance`: its shiny female, shiny, female sheet, else its own; none, "000" |
| on such a Pokémon: `skills_set`, each move `null` or with `db_symbol`, `pp` and `ppmax` | its moves; `pp` set stays between 0 and `ppmax` |
| on such a Pokémon: `forget_skill(move, delete_from_learnt := false)` | `move` forgotten, the next ones moving up; with `true`, no longer among the moves it has learnt |
| on such a Pokémon: `level` (set within 1 and the limit), `exp`, `exp_lvl`, `level_up()` | its level, its experience (set, its level stays), the next level's; one level more, false at the limit |
| on such a Pokémon: `item_holding` (`item_db_symbol`), `gender` (0, 1, 2; "i", "m", "f"), `genderless()`, `male()`, `female()`, `nature_id`, `nature_db_symbol`, `ability` (`ability_db_symbol`) | its held item's id, gender (its species' rate wins), nature and ability, read and set |
| on such a Pokémon: `learn_skill(move)`, `skill_learnt(move, only_in_move_set := true)` (`has_skill`), `add_ribbon(id)`, `remove_ribbon(id)`, `ribbon(id)` | a move learnt with fewer than four (true; null with four; false if known); known; a ribbon given, taken, worn |
| on such a Pokémon: `evolve_check(reason := &"level_up", extend_data)` | what it evolves into for `level_up`, `trade`, `stone` (the item), `tradeWith` (the Pokémon): `[species, form]`, false if none |
| on such a Pokémon: `status_poison(forcing)`, `status_paralyze`, `status_burn`, `status_frozen`, `status_sleep(forcing, turns)`, `status_toxic(forcing := true)`; `poisoned()`, `paralyzed()`, `burn()` (`burnt`), `asleep()`, `frozen()`, `toxic()`, `has_status()`; `can_be_poisoned()`, `can_be_paralyzed()`, `can_be_burn()`, `can_be_asleep()`, `can_be_frozen(skill_type)`; `status`, `status_count`, `fully_heal()`, `alive()` | a status given with none or forced, alive only; asked; whether it could take it by its types |
| on such a Pokémon: `ev_hp`, `ev_atk`, `ev_dfe`, `ev_spd`, `ev_ats`, `ev_dfs`, `iv_hp`…`iv_dfs`, `total_ev` | its effort and individual values by Studio's names, read and set |
| on such a Pokémon: `can_learn(move)` | null if it knows `move`, false as an egg or for a move its form learns only from an egg, else true; a condition reads null as false |
| `await skill_learn(index_or_pokemon, move)`, `enseigner_capacite(…)` | the party's Pokémon at an index (below 0 from the end), or one given, taught `move` as a level teaches it: its questions, the move teaching screen; true if learnt; a move it knows, false, nothing said |
| `await npc_trade_sequence(index, pokemon)` | the party's Pokémon at an index (below 0 from the end) traded for `pokemon`: it takes its place, seen and caught, "{given} is being traded with {received}!" (`wg.party.traded`), then the evolution a trade makes, forced; no Pokémon there, logged |
| `await take_screenshot(filename, scale)` | a photo of the map as it shows, without the message box, written as a PNG in the game's folder (the project's from the editor; exported, the executable's, on macOS the one holding the app); `%d` in `filename` is the first free number from 0; `scale` 1 to 3; a folder it cannot write to: `user://` instead, logged |
| `await credits()` | the credits (the `credits` screen, from Studio's `credits_config`, see [Set up the title screen](Set-up-the-title-screen)); the script waits until they end; once it has ended, its list ends and the game goes back to its title |
| `force_save()`, `forcer_sauvegarde()` | the game written at once, with no sound, in the slot played, else the first empty one, even with saving turned off; not while a battle is open |
| `await move_reminder(pokemon, mode)`, `maitre_capacites(…)`; `can_move_reminder_be_called(mode)`, `maitre_capacites_appelable(…)` | the move reminder for the party's Pokémon chosen in the party menu (variable 43; never set, the first), or one given; true if a move was learnt; whether it can be called: that Pokémon in the party, no egg, with a move to be reminded of |
| `pokemon_party.heal_party()`, `pokemon_alive(among := -1)`, `size()`, `empty()`, `full()`, `has_pokemon(id, level, form, shiny)` | the party healed, counted, searched |
| `pokemon_party.has_skill(move, index := false)` | a party member, not an egg, knows `move`, a name or Studio's number; with `true`, the first one's index; false if none |
| `pokemon_party.add_pokemon(pokemon)`, `remove_pokemon(which, by_id := false, all := false)` | a Pokémon given taken in: true in the party, the box's number when the party is full, false if none had room; the party's Pokémon at index `which` taken out, the others closing up; with `by_id`, the first of species `which` (an id or Studio's number), every one with `all` |
| `pokemon_party.dead()`, `alive()`, `first_pokemon_alive_index()`, `max_level()`, `specific_alive(id, test := Callable())` | none able to fight (empty too), or one; the first able to fight, null if none; the highest level, 0 if empty; one of species `id` able to fight, for which `test` (given Studio's view of it) holds too, a null `id` any species |
| `pokemon_party.switch_pokemon(a, b)` | two swapped; one index past the end, the other goes last |
| `pokemon_party.pokemon_index(id, level, form, shiny)`, `has_pokemon(…, index := false)`, `contain_matching_pokemon(…)`, `pokemon_skill_index(move)`, `has_ability(ability, index := false)`, `pokemon_ability_index(ability)` | the first such Pokémon's index (with `index`), false if none; an ability is its id or Studio's number |
| `pokemon_party.can_learn(move, index := false)`, `can_learn_index(move)`, `can_learn_or_learnt(move, index := false)`, `can_learn_or_learnt_index(move)` | one can learn `move` (not knowing it, not an egg), or can learn it or knows it; its index, false if none |
| `pokemon_party.find_pokemon({"db_symbol": &"eevee", "level": 5})` | the first whose Studio properties have those values, as Studio's view; null if none |
| `pokemon_party.has_enough_selectable_pokemon(banned := [])` | variable 6 is 1 or more and no more than the Pokémon not of `banned`'s species |
| `pokemon_party.level_max_limit`, `money`, `add_money(n)`, `lose_money(n)`, `repel_count` (`set_repel_count`, `get_repel_count`), `steps` | the level limit, the bag's money (never below 0), the Repel's steps left, the steps taken |
| `daycare.store(id, pokemon)`, `retrieve_pokemon(id, index)` (`retreive_pokemon`, `withdraw_pokemon`), `price(id, index)`, `get_pokemon(id, index, property)` | the day care `id`: a Pokémon left, false if full; taken back, null if none; its price; its `name`, `given_name`… (see [Run a day care](Run-a-day-care)) |
| `daycare.full(id)`, `empty(id)`, `has_egg(id)` (`layed_egg`), `retrieve_egg(id)` (`retreive_egg`), `retrieve_egg_rate(id)` (`retreive_egg_rate`) | two left, none left, an egg waits; the egg taken, null if none; the chance in 100 of an egg |
| `pokemon_index(&"has_skill", move)` | the Pokémon chosen in the party menu (variable 43) unless below 0 or never set, else the first knowing `move`; -1 if none |
| `fast_travel(x, y)`, `fast_travel(:north)` | the player finds its way to cell (x, y) of its map, or to its map's side, running |
| `await move_camera_to_event(event_id, seconds, block := true, {distortion = &"SMOOTH_DISTORTION"})`, `await move_camera_to_tiles(x, y, seconds, block := true, …)` | the view slides until the event (-1 the player) or the map's cell is at its centre, held within the map, and stays so until moved again; `block` false: the script goes on meanwhile |
| `demarrer_pc`, `set_ss`, `get_ss`, `attendre_event`, `attendre_fin_deplacement_cet_event`, `emotion_on_multiple_pnj`, `appel_menu_equipe`, `ajouter_pokemon`, `ajouter_stocker_pokemon`, `stocker_pokemon`, `ajouter_pokemon_param`, `renommer_pokemon`, `ajouter_renommer_pokemon`, `ajouter_oeuf`, `demarrer_combat` | the reference's French and short names of `start_pc`, `set_self_switch`, `get_self_switch`, `wait_character_move_completion`, `emotion_on_multiple_npc`, `call_party_menu`, `add_pokemon`, `store_pokemon`, `add_specific_pokemon`, `rename_pokemon`, `add_rename_pokemon`, `add_egg`, `call_battle_wild` |
| `input.press(&"B")`, `input.trigger(&"UP")` | Studio's button held, or pressed this frame, on its action (A `ui_accept`, B `ui_cancel`, the run's too, X `ui_focus_next`, Y `ui_focus_prev`, the directions, L, R, L2, R2, and L3, R3, START, SELECT, HOME on `button_l3`… with the reference's keys: 4, Y, F2; 5, U, F3; J, Insert; H, Pause; the semicolon, Home; and the pad's sticks pressed, start and back; HOME has none); another name never, said in the log |
| `game_temp.message_window_showing` | a message's box is open |
| `gp.charset_base` | the player's appearance set, `set_appearance_set()`'s; "" if none |
| `gp.search_item()` | the dowsing machine: true if an event named `OBJ_INVISIBLE` or with `invisible_` in its name, not deleted for good, is at most 10 columns and 7 rows away; the first by number, the player turned toward it, the `dowsing` sound played |
| `set_appearance(name)`, in a route's step | the character moving shows the game's character sheet `name`; on the player, a sheet of its own look changes nothing, its look already showing it by its state and ride |
| `await hm_bar_animation_on_map(pokemon)` | the field move bar for that Pokémon, the script waiting until it closes ([Surf and ride a bike](Surf-and-ride-a-bike)) |
| `pokemon_party.tint_time_set` | the day's set of tones |
| `game_temp.temp_team` | the team the party screen last chose (`game_temp` is one for the game, every script shares it) |
| `game_trainer.name`, `game_trainer.define_gender(girl)`, `set_gender(girl)`, `game_trainer.playing_girl` | the player's name and gender; true while a girl is played |
| `game_trainer.set_badge(n, region = 1, value = true)`, `has_badge(n, region = 1)`, `badge_obtained(…)`, `badge_counter()` | the badges, 8 a region (see [Give badges](Give-badges)) |

**Battles.** A word prepares the battle, played once the script ends, after its messages, as Studio's: what the script sets after the word applies to it. Studio's trainer `n` is the game's `trainer_n`.

| Word | Does |
|---|---|
| `data_trainer(n).name`, `data_trainer(n).trainer_class` | trainer `n`'s name and class in the language shown; empty for a trainer unknown |
| `start_trainer_battle(n, options := {})` | a battle against trainer `n`: its event's switch `A` off at once, `B` on if won; `options`: `bgm` (its music, else the trainer's), `disable`, `enable` (other switches); `troop_id` changes nothing. Variables 8 and 35 to 38 hold the trainers until it ends |
| `start_double_trainer_battle(n, second, options := {})`, `start_double_trainer_battle_with_friend(n, second, friend, options := {})` | two trainers side by side; a friend beside the player (a second trainer 0: one foe); switch 48 on as the battle starts, the friend fights on alone once the player's own are down, in that battle (the switch is left on) |
| `start_triple_trainer_battle(n, second, third, options := {})` | three trainers side by side, three at a time (the third in variable 37) |
| `start_triple_trainer_battle_with_friend(n, second, third, friend, second_friend, options := {})` | three trainers against the player and two friends beside them, three at a time (the friends in variables 36 and 38) |
| `call_battle_wild(&"rattata", 30)`, `call_battle_wild(&"metapod", 12, &"kakuna", 12)`, `call_battle_wild(pokemon, null)` | a wild battle: a species and level (`true` after them: shiny), two together, or a Pokémon the script made or kept, which keeps what the battle did to it |
| `trainer_eye_sequence(phrase, {"eye_bgm": …, "exclamation_se": …})` | the event's trainer walks up to the player, then says `phrase` (`"10, 28 …"` a line of Studio's files); `eye_bgm` a music file the game has, or a trainer's number for its encounter music; none, the `audio` config's `trainer_eye`; `exclamation_se` the effect as it spots the player; none, the `exclamation` sound; either may be `[name, volume, pitch]`, in hundredths |
| `battle_info_of(n, second := 0, friend := 0, third := 0, second_friend := 0)`, `setup_start_battle(info)` | a battle described, then played (three trainers, or two friends: a triple): `info.parties[0][0] = game_temp.temp_team` gives it the team chosen, `info.battle_bgm` its music, `info.max_level = 32` its level cap (the party given nothing back) |
| `info.add_party(1, [pokemon_from_hash({…})], "Marie", "Scientist", "dp_scientist_F", {&"mega_glasses": 1}, 255, 4, "17, 225 …", "17, 226 …")` | a foe described by hand where the trainer is 0 (`battle_info_of(0)`): its Pokémon, name, class, picture in `graphics/battlers/` (any case), bag, money per level, AI level, then what it says once it won and once it lost |
| `add_trainer(info, 1, n)` | Studio's trainer `n` on the foe's side, described by hand: its Pokémon a list to change (`info.parties[1][0].pop_back()`), the rest its own |
| `info.battle_id = 3` | the battle plays the game's battle script 3 (see [Battle scripts](#battle-scripts)); none written, it plays without, logged once |
| `game_temp.battle_can_lose = true` | after the word: losing does not send the player back, the list goes on |
| `game_temp.battle_proc = func(n): …` | after the word: called once the battle ends, `n` 0 won, 1 fled, 2 lost, -1 caught; not if none was played |
| `game_temp.battleback_name = "back_ice"` | the battles' background until the next warp, from `graphics/battlebacks/`; `""` the map's |

**Texts and messages.**

| Word | Does |
|---|---|
| `choice(variable_id, cancel_type, "12, 14 Tower", …)` | the next message asks these choices; the one taken, from 1, into `variable_id`; `"12, 14 …"` is line 14 of Studio's file 12 |
| `ext_text(file, line)` | that line of Studio's texts, in the language shown |
| `await message(text, cancel_type := 0, choice, …)` | `text` (or `"19, 168"`, a line of Studio's file 19) said, the script waiting until it is read, the player turned to this event unless switch 28 is on; with choices, the one taken, from 0 (`cancel_type`: the one cancelling takes, from 1; 0 none) |
| `await yes_no_choice(text, yes := null, no := null)` | true if the yes is taken; cancelling takes the no |
| `await show_message(&"received_pokemon", {pokemon = p, item = &"potion", num1 = 3, header = "…"})` | Studio's system message by name (`received_pokemon`, `give_nickname_question`, `is_nickname_correct_qesion`, `pokemon_stored_to_box`, `bag_store_item_in_pocket`, `pokemon_shop_unavailable`), its values from the options |
| `await name_player(default_name, character_filename, max_char := 12, {message = [43, 0], set_appearance = true})` | the player's name asked on the naming screen; the player's look and gender from the file's name (`hero_f_walk`: `hero`, a girl) |
| `say(words)`, `ask(words, choices)` | the engine's: Studio's markers are read in its dialog files only, so a script's own words use the engine's tags, `\img[713,icon]` as `[picture=icons/713]`, `\spd[1]` as `[speed=60/s]`: `say("[picture=icons/713]It is perfect to store a\n             Bike.")` ([Show a message](Show-a-message)) |
| `text.set_variable("[TEAM]", value)`, `text.unset_variable(token)`, `text.reset_variables()`, `text.set_plural(…)` | the values Studio's messages show; `text.NUMXR` as the token sets every number code (`[VAR NUM5(0001)]`…) |
| `text.set_pknick(pokemon, n := 0)` | `[VAR PKNICK(000n)]` says the Pokémon's name (a Pokémon of `actors`, or a text) |
| `scene.message_window.windowskin_overwrite`, `nameskin_overwrite`, `auto_skip`, `position_overwrite` | the next message only: its frame's skin, its name's skin, going on once written, its place (`&"top"`, `&"middle"`, `&"bottom"`) |
| `game_system.windowskin_name` | the frame of every message of the events from now on, until changed (`"m_22"`); `null` or `""` gives the player's frame back; read, that skin, else the player's frame. A message's own frame wins; kept by the save, a new game starts without it |
| `apply_message_font(5)`, `reset_message_font()` | every message of the events from now on written in Studio's font 5 (its file at the text's size), until reset; also `scene.message_window.apply_font(5)`, `.reset_font()`. Not saved |
| `scene.spriteset.sprite_picture(n).gif_done()`, `.gif_loop_disabled`, `.update()` | picture `n`'s GIF on its last frame; held there once ended; moved one tick |

**The rest of the game.**

| Word | Does |
|---|---|
| `quests.add_item(id, nb := 1)` | the item, by its symbol or its number, counted as obtained by the quests asking for it, none given (`bag.add_item` counts by itself) |
| `quests.start(n)`, `speak_to_npc(n, npc)`, `beat_npc(n, npc)`, `complete_custom_objective(n, objective)`, `show_goal(n, index)`, `goal_shown(n, index)`, `fail_quest(n)`, `finished(n)`, `failed(n)`, `get_earnings(n)`, `earnings_got(n)`, `check_up_signal()`, `id_of(n)`, `is_new(n)` (`new?`), `seen_by_player(n)` | the quests, by Studio's numbers ([Set up a quest](Set-up-a-quest)) |
| `ivars.reward = …`, `ivars.reward` | what Studio's scripts keep in `@reward`: one for the event's list as it runs, its next scripts reading it |
| `user_data.value(key)`, `user_data.set_value(key, kept)` | what Studio's scripts keep for the game, saved with it: `"wins.3"` reaches into a list; a Pokémon kept reads as the party's or the roaming one of its code, as it is now |
| `follow_me.smart_disable()`, `smart_enable()`, `reset_position()`, `update()` | the followers' line off (switch 98 remembers it was on, the player leads no one), back as it was, back on the player's cell; `update()` needs nothing |
| `follow_me.in_lets_go_mode()`, `player_pokemon_entities()`, `player_pokemon_lets_go_entity()`, `human_entities()`, `other_pokemon_entities()`, `follower_entities()` | switch 29; the first of variable 19's count alive; the one chosen in Let's Go mode, if it can follow; the actors following (variable 18), each with its `character_name`; the other party's (variable 20); all those following, in line: each Pokémon as Studio sees one |
| `follow_me.enabled`, `human_count`, `pokemon_count`, `other_pokemon_count`, `selected_follower`, `lets_go_mode` | read and set: switch 19, variables 18, 19, 20 and 21 (at most the line's last), switch 29 |
| `follow_me.get_follower(i)`, `each_follower(func(c): …)`, `is_player_follower(c)` | the follower at `i` from 0 as a character (the player when none is there); each one; whether `c` is one |
| `follow_me.set_positions([[x, y, direction], …])`, `set_player_follower_particles(shown)` | each follower put on its place at once, until the one before it steps; whether they show the ground's particles. `save_follower_positions()` and `reload_position_after_battle()` need nothing |
| `dynamic_light.start()`, `start(func(dl): dl.add(…))`, `stop()`, `stop_delay()`, `started()`, `add(character, kind, animation, zoom_tick, opacity_tick, scale)`, `switch_on(n)`, `switch_off(n)`, `light_sprite(n)` (`on`, `update()`, `scale_to(scale, ticks)`), `saved(n)` | Studio's `dynamic_light` and `<module>::DynamicLight`: the dark map's lights ([Light a dark map](Light-a-dark-map)); a growing light's `type:` is left out, every light grows from its `scale`; `saved(n)` is the reference's game state's entry `n`, or null |
| `particles.add_particle(gp, :rock_climb)` | the particle on the cell the character stands on, where it plays (`Wildgrass.particles.show()`) |
| `particles.add_named_particle(:name, gp, :rock_climb)` | the same, unless the one shown by that name is still on |
| `storage.lets_go_follower`, `storage.lets_go_follower = pokemon` | the one chosen in Let's Go mode (a Pokémon as Studio sees it, or null); set to one, its engine Pokémon or null |
| `await shop.open_shop(goods, prices, options)`, `await shop.pokemon_shop_open(goods, prices, params, options)`, `await shop.sell_items()`, `shop.has_items_to_sell()` | a shop opened, the script waiting until it closes; `TMP1` then -1 (nothing shown), 0, 1, 2 (items or species bought), 3 (sold out). Goods by symbol or Studio's number; `{"show_background": false}` hides the background ([Open a shop](Open-a-shop)) |
| `shop.add_limited_shop(shop, items, quantities, options)`, `add_items_to_limited_shop`, `remove_items_from_limited_shop`, `shop_list(shop)`; `shop.add_new_pokemon_shop(shop, ids, prices, params, quantities, options)` (also `create_new_pokemon_shop`), `add_pokemon_to_shop` (also `refill_pokemon_shop`), `remove_pokemon_from_shop`, `pokemon_shop_list(shop)` | the limited shops, saved with the game; `{"shop_rewrite": true}` empties one first, `{"pkm_rewrite": true}` puts a Pokémon in place of its species and form's |
| `shop.create_new_limited_shop`, `refill_limited_shop`, `remove_from_limited_shop`, `remove_from_pokemon_shop`; `shop.ouvrir_magasin`, `ajouter_un_magasin_limite`, `ajouter_objets_magasin`, `enlever_objets_magasin`, `ouvrir_magasin_pokemon`, `ajouter_nouveau_magasin_pokemon`, `ajouter_pokemon_au_magasin`, `enlever_pokemon_du_magasin` | the same words by the game state's shop's names and the interpreter's French names |
| `wild_battle.check_fishing_chances(rod)`, `any_fish(rod, start)`, `any_hidden_pokemon(rod, start)` | a fish bites; a rod, Rock Smash (`&"rock"`) or Headbutt (`&"headbutt"`) finds a Pokémon |
| `wild_battle.start_battle(id, level, ...others)`, `init_battle(id, level, ...others)` | a wild battle played once the script ends (as `call_battle_wild`), or kept for the next event's wild battle; species and levels, or Pokémon ready |
| `wild_battle.available()`, `is_roaming(pokemon)`, `encounter_amount(group)` | `available?`: a wild Pokémon can come out here; `is_roaming?`; how many come out at once from a group |
| `wild_battle.compute_fishing_chain()`, `reset_encounters_history()`, `load_groups()` | the fishing chain (20 at most), ended; the countdowns drawn again |
| `wild_battle.add_roaming_pokemon(chance, proc_id, pokemon)`, `remove_roaming_pokemon(pokemon)`, `roaming(pokemon)`, `roaming_pokemons()`, `each_roaming_pokemon(block)`, `on_map_viewed()` | a Pokémon (or Studio's hash) made to roam by the reference's route `proc_id` (the `routes` of `studio_wild_battle.gd`: 0 and 1 as the reference's, a game may add its own), and the rest of the reference's roaming words (see [Make a Pokémon roam](Make-a-Pokemon-roam)) |
| `gm.scroll_up(distance)`, `scroll_down`, `scroll_left`, `scroll_right` | the view nudged |
| `gm.autoplay()` | the map's music and ambience again, the ride's music while the player rides; a map naming none keeps the one playing |
| `gm.data(x, y, z)`, `gm.set_data(x, y, z, id)` | Studio's tile id on a cell of the map shown, on its layer `z` (0 to 2), as Studio's map file numbers it (from 384; 0 off the map); set, the cell's pictures, passage and tags turn into the id's, as a cracked floor turns, until the map is shown again. An id the map does not use, of another priority, or more pictures than the old: the id reads the new, what is drawn not wholly, logged |
| `gm.get_tile(x, y)`, `detect_invalid_tile(x, y, width, height, tile_id)` | the id of the cell's highest tile, 0 if none; whether a cell of the zone has `tile_id` highest (a floor puzzle not finished) |
| `gm.system_tag_here(x, y, tag)` | true if the cell (`x`, `y`) of the map has the system tag `tag` (`SystemTags.RClimb`) |

## Battle scripts

Studio's battle scripts (`Data/Events/Battle/00003 PalbolskyBattle.rb`) say what happens at a battle's moments. You write each once, as for the events' scripts, as a `WgBattleScript` ([Drive a battle in code](Drive-a-battle-in-code#a-battles-own-script)) with Studio's words; an event's `info.battle_id = 3` plays it.

| What | Where |
|---|---|
| A battle script written | `res://studio/battle_scripts/00003.gd`, its number on five digits; the folder named in *wildgrass/studio/battle_scripts* |
| A battle script to write | `res://studio/battle_scripts/to_translate/00003.gd`: the Ruby quoted, Studio's comments left out; written again at each import until a `func` is written in it |

The maps import ends saying how many wait. A written one's lines of Studio's files (`"17, 206 …"`) are imported as the messages' words. Its moments, each given the battle:

| Studio's event | Moment |
|---|---|
| `:logic_init` | `prepare(battle)`: an effect added, to a side's (`bank_effects[0].add`: `battle.side_effects[0].append(…)`) or a place's (`add_position_effect`: `battle.place_effects_at(0, 0).append(…)`) |
| `:pre_battle_begin` | `before_sending(battle)`, after the challenge words |
| `:battle_begin` | `on_begin(battle)`, everyone sent out |
| `:after_attack` | `after_attack(battle, user, move)`; `battle.blows` says each target hit, critical and effectiveness |
| `:trainer_dialog` | `before_others_choose(battle)`: `$game_temp.battle_turn` is `battle.turn` |
| `:AI_force_action` | `choice_of(battle, battler)`, asked for each Pokémon an AI controls rather than once an AI: `battler.side` and `battler.trainer_index` say whose (Studio's AI 0 is the first ally's if any, else the first foe's); `bench(battle, battler)` is the rest of its party able to come; return `WgBattleChoice.switch_to(other.party_index)`, or null for its mind's |
| `:after_action_dialog` | `after_actions(battle)`, every action played, before the turn's end |
| `:battle_phase_end` | `on_turn_end(battle)`: Studio never calls it, the engine does |

Studio's words there:

| Word | Does |
|---|---|
| `show_message(battle, "17, 206 …", …)` | lines, each waiting for Confirm |
| `show_event_message(battle, "17, 212 …")` | the foe's trainer comes in to say them, then goes |
| `bgs_play(battle, "BGS_Crowd_BW2", 100, 100)`, `bgs_fade(battle, 1000)` | an ambience (any case), faded out in milliseconds |
| `bgm_pitch(battle, 110)` | the music goes on quicker, from where it is |
| `wait(battle, 0.5)` | a pause, in seconds |

```gdscript
extends "res://addons/wildgrass/studio/studio_battle_script.gd"


func on_begin(battle: WgBattle) -> void:
	show_event_message(battle, "17, 212 :[name=Palbolsky]:My first Pokémon...")
```

## From Ruby to GDScript

Where Studio's script only reads or writes what an engine service holds, write the engine's own call through `engine` (`engine.bag`, `engine.party`…): the engine has no Studio word for it. The table gives those met so far.

| Ruby | GDScript |
|---|---|
| `gv[26]`, `$game_variables[26]`; `gv[26] = 3` | `gv(26)`; `set_gv(26, 3)` |
| `gs[12]`, `$game_switches[12]`; `gs[12] = true` | `gs(12)`; `set_gs(12, true)` |
| `<module>::Var::TMP5`, `<module>::Sw::Gender`, `<module>::SystemTags::TGrass` | `Var.TMP5`, `Sw.Gender`, `SystemTags.TGrass` |
| `$game_player`, `$bag`, `$pokedex`, `$actors`, `$quests`, `$user_data`, `$scene`, `$game_system`, `$trainer`, `$game_temp` | `gp`, `bag`, `pokedex`, `actors`, `quests`, `user_data`, `scene`, `game_system`, `game_trainer`, `game_temp` |
| `open_shop(…)`, `pokemon_shop_open(…)`, `add_limited_shop(…)`, `PFM.game_state.shop.refill_pokemon_shop(…)`, `GamePlay::Bag.new(:shop).main` | `await shop.open_shop(…)`, `await shop.pokemon_shop_open(…)`, `shop.add_limited_shop(…)`, `shop.refill_pokemon_shop(…)`, `await shop.sell_items()` |
| `hm_bar_animation_on_map(@pokemon)`, `pfm_text.set_pknick($actors[index])`, `$game_map.autoplay`, `gp.surfing?` | `await hm_bar_animation_on_map(memory.pokemon)`, `text.set_pknick(actors.at(index))`, `gm.autoplay()`, `gp.surfing()` |
| `gm.data[gp.x, gp.y, 1]`, `gm.data[gp.x, gp.y, 1] += 1` | `gm.data(gp.x, gp.y, 1)`, `gm.set_data(gp.x, gp.y, 1, gm.data(gp.x, gp.y, 1) + 1)` |
| `if gp.search_item` (a condition) | `return gp.search_item()` |
| `ge(38).set_appearance($user_data[:player_team][0].character_name)` | `ge(38).set_appearance(user_data.value("player_team.0").character_name)` |
| `<module>::Text.set_variable(<module>::Text::NUMXR, gv[44].to_s)` | `text.set_variable(text.NUMXR, str(gv(44)))` |
| a branch's condition opening a screen or asking, true or false once answered | `await` the word in it (`not await <word>()`): the branch waits for the answer, as the reference's |
| `$user_data[:wins][3] = true` | `user_data.set_value("wins.3", true)` |
| `@reward = party.last.dup` | `ivars.reward = info.parties[1][0].back()` |
| a method ending in `?` | the same without it: `player_spotted(3)`, `bag.contain_item(&"potion")` |
| `:town_map` | `&"town_map"` |
| `@choices` | `memory.choices` |
| `<module>::TJN.force_update_tone` | `force_update_tone()` |
| `data_trainer(3).class_name` | `data_trainer(3).trainer_class`: GDScript keeps `class_name` for itself |
| `Input.press?(:B)`, `Input.trigger?(:UP)` | `input.press(&"B")`, `input.trigger(&"UP")`: Godot keeps `Input` for itself |
| `PFM.game_state.add_money(2000)` | `engine.bag.add_money(2000)`: the engine's own, never below 0 nor above the bag's most |
| `$actors[i].skills_set.any? { \|skill\| skill.db_symbol == :surf }` | `actors.at(i).skills_set.any(func(skill: Variant) -> bool: return skill.db_symbol == &"surf")` |
| `$actors[gv[43]].can_learn?(:surf)`, `skill_learn(gv[43], :surf)` | `actors.at(gv(43)).can_learn(&"surf")`, `await skill_learn(gv(43), &"surf")` |
| `pokemon = <module>::Pokemon.new(:porygon, 30, false, false, -1, { trainer_id: 86548, captured_in: 11, captured_at: Time.new(2023, 7, 3, 15, 3) })`, `npc_trade_sequence(gv[<module>::Var::Party_Menu_Sel], pokemon)` | `var pokemon = pokemon_from_hash({"id": &"porygon", "level": 30, "trainer_id": 86548, "captured_in": 11, "captured_at": Time.get_unix_time_from_datetime_dict({"year": 2023, "month": 7, "day": 3, "hour": 15, "minute": 3})})`, `await npc_trade_sequence(gv(43), pokemon)` |
| `take_screenshot("technical_demo.png", scale = 2)` | `await take_screenshot("technical_demo.png", 2)` |
| `$scene.call_scene(<module>::CreditScene)`, `force_save` | `await credits()`, `force_save()` |
| `Util::Warp.to(5, "Nurse", 1, offset_y: 0)` | `await to(5, "Nurse", 1, 0, 0)`: GDScript names no argument |
| `can_move_reminder_be_called?`, `!move_reminder` | `can_move_reminder_be_called()`, `not await move_reminder()` |
| `$actors[0].poisoned?`, `$actors[0].toxic?` | `actors.at(0).pokemon.status == &"poison"`, `== &"toxic"` |
| `@pokemon.item_db_symbol` | `memory["pokemon"].pokemon.held_item` |
| `data_type(type).name`, `data_move(:hidden_power).name` | `engine.texts.label(engine.types.find(type).name)`, `engine.texts.label(engine.moves.find(&"hidden_power").name)` |
| `<module>::FollowMe` | `follow_me` |
| `<module>::Particles` | `particles` |
| `gp.follower.is_a?(Game_Event)`, `gp.follower != ge(16)`, `@followers[0] != @follower` | `gp.follower.walker is WgEvent`, `gp.follower.walker != ge(16).walker`, `memory["followers"][0].pokemon != memory["follower"].pokemon`: each word gives a new view, compare what it shows |
| `list[0]` on an empty list (`nil` in Ruby) | `list[0] if not list.is_empty() else null` |
| `&&`, `\|\|`, `!`, `nil` | `and`, `or`, `not`, `null` |
| `list.map { \|x\| … }`, `.each do … end` | `list.map(func(x): …)`, `for x in list:` |
| keyword arguments `f(1, volume: 80)` | a Dictionary last: `f(1, {"volume": 80})` |

## Check it

- `res://maps/events.txt` ends with `Scripts to translate: N`, and counts each script not written by the method it calls (`script heal_party`).
- At play time, a script not written logs once `not handled yet: a script to write: res://studio/scripts/to_translate/<hash>.gd`; a route's step, `a route's script to write:` and its Ruby.
- A body that does not compile is logged once with its map, event and page, and skipped (see [Write an event script](Write-an-event-script)).

## See also

- [Write an event script](Write-an-event-script): scripts in any game, the engine's own words, a context of your own.
- [Studio: import a project](Studio-Import-a-project): the maps import that takes the scripts.
- [Studio: what runs](Studio-What-runs): what else of an event waits.
- [Set story flags](Set-story-flags): `variable_n` and `switch_n` in conditions.
