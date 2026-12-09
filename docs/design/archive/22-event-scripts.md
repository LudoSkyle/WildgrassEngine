# Feature 22 — Event scripts

Status: in progress. Done: step 1 (scripts, script conditions, route
steps' scripts, the engine's first words, the setting), step 2 (Studio's
first words, the importer's translation, the project's translations),
step 3 (the party's words), step 4 (characters lifted, the view nudged),
step 5 (sheets animated, characters led, paths found). Next: step 6,
emotions.

> **Since feature 22b** (05/12/2026): the engine translates no Ruby. A
> developer writes each of Studio's scripts by hand in GDScript
> (`studio/scripts/<hash>.gd`); "the translator" below is history, and
> its rules are the guide to writing them. See `22b-scripts-by-hand.md`.

Events say most things with commands (feature 21). What commands cannot say,
a script says: a few lines of GDScript an event runs, or a condition it
tests. This feature gives events their scripts, in two layers:

- **The engine's words**, for any game: a game written by hand in Godot
  writes its scripts with them, and needs nothing else.
- **A tool's words**, a module on top, optional: Studio's first (its
  scripts' names, as a Studio script would call them), another tool's
  later. An importer writes a tool's scripts in its words; a developer who
  ports a script by hand writes the same.

Studio's data stay read as they are (feature 10): scripts are the one place
where a tool's language becomes GDScript. If Studio one day writes its
scripts in GDScript with the same words, they run as they are.

## A script

| Where | What |
|---|---|
| `WgEventScript` (a command) | `source`: GDScript statements; the list waits until they end (`await` allowed: a message, a choice, a walk) |
| `WgEventIf`, kind `SCRIPT` | `source`: a GDScript expression, true or false |
| `WgMoveStep`, kind `CALL` | `call`: GDScript statements, run as the step |

A game writes them in the inspector or in a scene file; an importer writes
them for its tool.

**How it runs.** At first use, a script is wrapped and compiled once (kept
for the next runs), as a class extending the project's script context:

```gdscript
extends WgScriptContext          # or the project's context, see below

func run() -> void:
	give_item(&"potion")         # the script's lines
	await say("Here you go!")
```

A condition is `func check(): return (<source>)`, its answer seen as it is:
one that is not `true` or `false`, or that waits, is logged and is false.
Compiling takes about 0.15 ms; a script that does not compile is logged
once, with its map, event, page and command (its line n is the compiled
class's line n + 3, as Godot's error says), and is skipped (a condition is
false). A map's scripts are compiled together, each an inner class of one
script (see 21, *Scripts compiled ahead*): Godot's errors while they run
give that script's lines, not the script's own; and one that does not
compile has its error shown by each half holding it, before it is compiled
alone and logged with its place as above. Typing warnings (untyped declarations, unsafe access…) do not stop
a script, whatever the project's settings. A route step's script runs at
once, its route not waiting for it; `this` is the moving event.

**A context per list.** A list running gets one context, and its scripts
share it: `this` (the event, or null), `memory` (a Dictionary kept for the
whole list, where a script leaves what the next one reads).

## The engine's words (`WgScriptContext`)

For any game, in the engine's own vocabulary; each feature adds its own.
The first set:

| Word | Does |
|---|---|
| `this`, `player`, `character(n)` | the event, the player, a character as commands name them |
| `flag(name)`, `set_flag(name, on := true)` | a story flag (feature 7) |
| `value(name)`, `set_value(name, v)` | a story value |
| `local(letter)`, `set_local(letter, on, event := 0, map := &"")` | a local switch |
| `say(text)`, `ask(question, choices) -> int` | a message, a choice (awaited) |
| `give_item(id, count := 1)`, `take_item(…)`, `has_item(id)`, `item_count(id)` | the bag (feature 8); `give_item` receives it as any gift (`bag.receive`, its `given`) |
| `sees_player(reach, side := 0)`, `player_in_line(reach, direction)`, `player_in_rect(size)` | as feature 21's conditions |
| `wait(seconds)`, `transfer(map, cell, facing := Vector2i.ZERO)` | as the commands |
| `start_common(n)`, `play_effect(name, volume, pitch)` | as the engine's |
| `player_in_circle(distance_squared)` | as feature 21's condition |
| `memory`, `this`, `player` | the list's memory, its event, the player |
| `erase(event)`, `erase_forever(event)` | this event, or `event`, removed until its map is built again, or for good (feature 21) |
| `party`, `trainer`, `give_pokemon(species, level, options := {})` | the party and the trainer; a Pokémon made and added (feature 23) |
| `next_message_asks(choices, answered, cancel := -1)` | the list's next message asks `choices`, `answered` given the index taken (feature 23) |
| `engine` | `Wildgrass`: every service, for what has no word yet |

## A tool's words: a module

A module is a script extending `WgScriptContext` with a tool's words, in
the tool's own folder (`addons/wildgrass/studio/studio_script_context.gd`
for Studio). A project has one script context: the setting
`wildgrass/events/script_context` (default: `WgScriptContext`). Installing
the Studio layer sets Studio's. A game that wants words of its own extends
its context and names its own script in the setting. Nothing of the
engine depends on a module.

**Studio's words.** The names Studio's scripts call, doing what they do in
Studio, on the engine's services. A word the engine cannot do yet logs
"not handled yet: <word>" once and does nothing. They come with the
features that do them (the party with the party, battles with battles…);
first: `gv`, `set_gv`, `gs`, `set_gs`; `gp`, `ge()`, `get_character()`
(`x`, `y`, `direction`, `moveto()`); `set_self_switch`, `get_self_switch`;
`player_spotted`, `trainer_spotted`, `player_spotted_rect`,
`trainer_spotted_rect`, `player_spotted_directional`, `detect_player`,
`detect_player_rect`, `detect_player_circle`; `delete_this_event_forever`,
`delete_event_forever`, `delete_event`; `text.set_variable`,
`text.unset_variable`, `text.reset_variables`; `cry_pokemon`. With the
party (feature 23): `actors`, `pokemon_party`, a Pokémon's members,
`pokemon_from_hash`, `add_pokemon`, `add_specific_pokemon`,
`add_rename_pokemon`, `choice`, `ext_text`. Next, with their features: the
items with their messages (`give_item`, `add_item`, `pick_item`), the
following Pokémon, the sheets' animations, emotions…

**From Ruby to GDScript**, the rules an importer and a developer follow:

| Ruby | GDScript |
|---|---|
| `gv[26]`, `$game_variables[26]` | `gv(26)`; `gv[26] = 3` is `set_gv(26, 3)` (GDScript cannot index an object by a number) |
| `gs[12]`, `$game_switches[12]` | `gs(12)`; `set_gs(12, true)` |
| `$user_data[:wins]`, `$user_data[:wins][3] = true` | `user_data.value("wins")`; `user_data.set_value("wins.3", true)`, a list item by item (feature 23) |
| `gp`, `$game_player` | `gp`: the player as Studio sees it (`x`, `y` from its map's origin, `direction` 2, 4, 6 or 8) |
| `ge`, `ge(3)`, `get_character(3)` | `ge()`, `ge(3)`, `get_character(3)` |
| a method ending in `?` | the same without it: `player_spotted(3)`, `bag.contain_item(&"potion")` |
| `:town_map` | `&"town_map"` |
| `$actors`, `$bag`, `$quests`, `$pokedex`… | `actors`, `bag`, `quests`, `pokedex`…: the engine's, with Studio's method names |
| `Module::Name.method` | `name.method`: the module's last name in snake_case |
| `@choices` | `memory.choices` |
| `&&`, `\|\|`, `!`, `nil` | `and`, `or`, `not`, `null` |
| `list.map { \|x\| … }`, `.each`, `do … end` | `list.map(func(x): …)`, `for x in list:` |
| keyword arguments `f(1, volume: 80)` | a Dictionary last: `f(1, {volume = 80})` |

## Characters lifted and the view nudged (step 4)

The sample's elevators, its teleporters and its library's scene lift a
character pixel by pixel (Studio's `offset_screen_y`), loop until it is
high enough, and nudge the view along (`gm.scroll_up(16)`). Without these
words a loop never ends and the game stands still: 37 of the sample's 59
doors.

**The engine's**, for any game:

| Word | Does |
|---|---|
| `WgWalker.look_offset` (`Vector2`, game pixels) | moves what the walker shows, its cell unchanged |
| `WgWalker.shadow_offset`, `WgWalker.shadow_shown` | moves its shadow, hides it |
| `Wildgrass.screen.scroll_by(pixels)` | moves the view at once, held within the map, as a scroll does (step 2 of feature 21) |
| `Wildgrass.followers.put_back()` | the line back on the traveller's cell, hidden (what `enabled` does when it changes) |

The player's look offset, shadow offset and shadow are kept by the save,
with where it stands (the `map` part), as the reference keeps its player.

**Studio's**, in the Studio layer:

| Studio | Words |
|---|---|
| a character's `offset_screen_x`, `offset_screen_y` | its `look_offset`, in Studio's screen units: 32 a cell, so a game pixel is `tile_size / 32` of one; `nil` is 0 |
| `offset_shadow_screen_x`, `offset_shadow_screen_y` | its `shadow_offset`, the same units |
| `shadow_disabled` | not `shadow_shown` |
| a character's `z` | under 1: `below`, drawn under its level's walkers (an escalator's steps, an elevator's light). Studio draws it 32 pixels a unit higher in its order, which hid a character standing two cells above it, on the escalator, behind it: the engine draws it under any walker of its level instead. From 1 up: on level `z - 1`, if standing (as on a bridge's deck). Read: 0 below, else its level + 1 |
| `reset_follower` | on the player, its line put back (Studio lets go of the characters following it); on an event, nothing: no event leads a line yet |
| `leave_cycling_state` | nothing: the engine has no bike yet, the player never rides |
| `gm` (`$game_map`): `scroll_up`, `scroll_down`, `scroll_left`, `scroll_right(distance)` | `Wildgrass.screen.scroll_by()`, Studio's distance in its map units: 128 a cell |
| `follow_me`: `smart_disable()` | the followers' line off if it is on, remembered (kept by the save) |
| `follow_me`: `smart_enable()` | the line on if a `smart_disable()` once found it on (remembered as the reference's, never forgotten), else off |
| `follow_me`: `update()`, `reset_position()` | nothing to do (the line follows by itself); the line put back |

**The translator** (the rules above): a character's `offset_screen_x`,
`offset_screen_y`, `offset_shadow_screen_x`, `offset_shadow_screen_y`,
`shadow_disabled` and `z` read and written, `+=` and `-=` on them; Ruby's
`a = b = value` as two lines (`b = value`, then `a = b`); `reset_follower`
and `leave_cycling_state` called on a character; `gm`'s scrolls; a
module's `FollowMe` as `follow_me`.

**Checked** on the sample: every door gone through (`doors.gd`) leads to its
map with the screen as it should be, the scenes given a minute to play.

## Sheets animated, characters led, paths found (step 5)

The sample's elevator animates its floor and doors from their sheets
(`animate_from_charset`, 193 times with the routes' steps) and waits for
them (`wait_charset_animation`); its guides lead the player
(`get_character(20).set_follower(gp)`), find their way
(`find_path(to: [18, 46])`, 39 times) and are waited for (`wait_event(20)`,
31 times). Without these words nothing moves: the tower's tour stands
still, the elevator shows no ride.

**The engine's**, for any game:

| Word | Does |
|---|---|
| `WgWalker.animate_sheet(cells, ticks, options)` | shows cells of its sheet in turn (`Vector2i(column, row)`, the rows in its sprite's order), each `ticks` of RPG Maker's 60 a second, the first at once, facing each cell's row, its own walking animation held meanwhile; options `repeat` (true: for ever; n: n times), `last_frame_delay` (when it repeats, the last cell held its ticks once more, as the reference's), `reset_at_end` (the first cell shown at the end; else the last stays, and an event shows its column at rest from then); `is_sheet_animating()`, `is_sheet_animation_ending()` (one that does not repeat for ever), `stop_sheet_animation()`; not saved |
| `WgWalker.wait_for_sheet` | true: it takes no step of its own (its route, a walk, its controller) while an animation that ends runs, a route's waits counted first; false again once one ends (a route's `wait_charset_animation`) |
| `Wildgrass.walkers.lead(leader, follower)`, `let_go(leader)`, `led_by(leader)` | `follower` takes a step each time `leader` starts one, as the reference's followers: by the way `leader` faces, the other axis first, then along it two cells or more apart, back when on its cell; the same way for a diagonal step; at `leader`'s pace; one still stepping follows once its step ends; put on `leader`'s cell when `leader` is (`WgWalker.placed`). The player led too, whoever drives it |
| `Wildgrass.events.walk_path(walker, target, options)` | `events/path.gd`, the reference's path requests: a search over a few ticks (150 cells a tick, and never more than 4 ms of one: one cell at least), the cheapest cells first, a cell costing 10 or what the `path_cost(cost, cell, walker)` filter hook says, going on straight one less; the walker walks the way found before any route imposed on it; on its cell before each step, the way blocked within 9 steps, or the walker it goes to moved: searched again; it ends once the walker stands or steps within `radius` cells of `target` (a world cell, or a walker); none found: searched again a second later while `tries` (5; -1 or `&"infinity"`: always) last, else it ends; `running`: an event at RPG Maker's speed 4, the player running. `is_forced(walker)`, `stop_path(walker)` |
| `WgEventWaitForMoves.character` | -2 (the default): every route and path; else that character's only (RPG Maker's `wait_character_move_completion`) |
| a script's `wait_for_moves(number)`, `wait_for_sheet(number)` | the list waits, once the script ends, as the command does, or until that character's sheet animation ends; the run's `hold(until)`, as the reference's interpreter flags. A route's step: `moving`, the character whose route runs it; its `wait_for_sheet()` makes that character wait |

**Studio's**, in the Studio layer:

| Studio | Words |
|---|---|
| a character's `animate_from_charset(lines, duration, reverse:, repeat:, last_frame_delay:, reset_at_end:)` | `animate_sheet()`: each line its 4 columns, `duration` RPG Maker frames shared out (`round(duration / cells)` ticks each), `reverse` the cells backwards; `repeat` true, false or a count; also a script's own word (this event's, a route step's character) |
| `wait_charset_animation(id)` | `wait_for_sheet()`: Studio's 0 the player, none this event; in a route's step, the character waits for its own |
| `cancel_charset_animation` | `stop_sheet_animation()` |
| a character's `set_follower(other)`, `set_follower(nil)` | `lead(self, other)`; nil: as `reset_follower`, which now lets go of the whole line led, then puts the player's line back (step 4) |
| a character's `find_path(to:, radius:, tries:, running:)`, a script's own (this event's) | `walk_path()`: `to` a cell `[x, y]` (from the map's origin) or a character; `tries: :infinity` searches until found; a `type:` reported |
| `stop_path` | `stop_path()` |
| `wait_character_move_completion(id)`, `wait_event(id)` | `wait_for_moves()`, Studio's 0 the player, none this event |
| the paths' costs | the `path_cost` hook by system tag, as the reference's: road 2, sand 4, grass 20, swamp border 20, deep swamp 30, Mach bike 1000, others 10 |
| a character's `move_random_within_zone(lx, rx, ty, dy)`, a script's own (in a route's step, the character moving) | `routes.step_random_within()`: columns `lx` to `rx`, rows `ty` to `dy` of its map, ends included and taken either way round, as the reference's |
| a character's `move_random_within_systemtag(tag)`, a script's own | `routes.step_random_on_tile()` on data `system_tag`, Studio's number as its name; `SystemTags.TGrass` for `<module>::SystemTags::TGrass` (Studio's names, `studio_system_tags.gd`) |
| a script's own `moveto(x, y)` (in a route's step, the character moving) | the character's `moveto()` |

**The translator**: these calls on a character (`gp`, `ge(n)`,
`get_character(n)`) and as a script's own (this event's); a route's step
calling them on the moving character; `find_path`'s keyword arguments as
the Dictionary last, `:infinity` as `&"infinity"`; Ruby's `reverse:true`,
a keyword argument without a space, read as one.

**Checked** on the sample: the tower's tour played from its door, at each
stop Malo on his path's cell and the player he leads right behind him;
the elevator's ride, its two sheets animated their count of times, every
cell shown, the list held until the doors' ends, the ride as long as
Studio's; every door still.

## Emotions over characters (step 6)

The sample's characters show what they feel over their heads: a trainer's
`!` before he walks to the player, a `?`, a note, a heart
(`emotion(:exclamation)`, 47 scripts and 4 routes' steps). Studio draws
them as its particles: `Data/Animations/Particles.dat`, a small program
per particle, its picture in `graphics/particles/emotions.png`, its sound in
`audio/particles/`. Without them the scenes play, but nobody reacts.

**The engine's**, for any game: particles, as the reference's.

| Word | Does |
|---|---|
| `WgParticle` (a resource) | three states, `enter`, `stay`, `leave`, each a `WgParticleState`: `ticks` (its length), `loop`, `actions` (one Dictionary or none per tick, done in the reference's order: `state` (another state), `zoom`, `texture`, `place` (`center`: the foot of its cell; `grass`: the same, under its character standing above it; `character`: its character's foot, following it), `angle`, `z` (drawn as if so many pixels lower), `offset_y`, `offset_x` (raised, moved left), `opacity`, `sound` (an effect played; `player_sound`: only for the player), `wait` (ticks still), `chara` (its picture a character sheet), `rect` (the part shown)) |
| `Wildgrass.particles.show(walker, particle, options)` | shows `particle` (a `WgParticle`, or its id: `res://particles/<id>.tres`) on the cell `walker` stands or steps into, its first tick at once, then at RPG Maker's 60 ticks a second once every walker has moved: `enter`, then `stay`; once its character leaves the cell, `leave`; a state over that does not loop ends it. Options: `offset_y`, `offset_x` (added to its actions' own), `state` (the one it starts in). None on a character showing nothing. Drawn among the walkers, sorted with them; gone with its map; not saved |
| a script's `show_particle(number, particle, options)` | the same on character `number` (as `character()` names it) |
| a script's `wait_after(seconds)` | the list waits so long once the script ends (the reference's interpreter wait) |
| a script's `say_after(text, options)` | `text` said once the script ends, the list waiting until it is read, the script going on meanwhile, as the reference's interpreter shows a script's messages; `options` as the dialogue's (`values`, `speaker`) (step 7) |
| `Wildgrass.events.routes.wait_moves(walker, ticks)` | the route or the moves of its own of `walker` wait so many ticks; in a route's step, the step takes its tick |

**Studio's**, in the Studio layer:

| Studio | Words |
|---|---|
| `Particles.dat` | the importer writes each particle of terrain 0 named by a symbol as `res://particles/<name>.tres` (the 12 emotions, the dust, the sand, the snow, the splashes…); its pictures to `res://graphics/particles/`, its sounds to the effects (`audio/effects/particles/`); Studio's depth (`add_z`) in its screen units, at its characters' tile zoom (`display_config.json`). Reported and left: a particle of another terrain, or numbered (the grass: the engine's grass and prints stay its own), a sound whose file is missing (Studio plays nothing), an action the engine has not (`set_z`) |
| `emotion(type, char_id = 0, wait = 34, params = {})` | `show_particle()`, then `wait_after(wait / 60)`; `params`' `oy_offset`, `ox_offset` as the offset; a character not found reported (Studio raises) |
| `emotion_on_multiple_npc(type, ids, wait, params)` | `emotion()` on each |
| a character's `emotion(type, wait = 34, params = {})` | `show_particle()` on it, then `wait_moves(wait)`: in a route's step, the route waits |

**The translator**: `emotion` on a character (`gp`, `ge(n)`,
`get_character(n)`); the script's own `emotion` and
`emotion_on_multiple_npc` are words of the context. Ruby's
`emotion(:exclamation, wait=70)` gives 70 as the second argument, the
character, as Ruby does.

**Checked** on the sample: each particle imported compared with Studio's
`Particles.dat.yml`, read apart (a new judge); in the tower, Malo's `!`
at his welcome (a route's step) and at the end of his tour (a script, on
event 20), each shown over his cell as long as Studio's, the list waiting
its 34 ticks; every door still.

## Items found and given (step 7)

The sample's balls on the ground and its gifts are scripts:
`pick_item(:stardust)` (12 events), `give_item(:intriguing_stone)`,
`give_item(:poke_ball, 10)`, `give_item(:hm03)` (35), and the bag asked
or changed silently: `$bag.add_item`, `contain_item?`, `remove_item`,
`has_item?`, `item_quantity` (39). Untranslated, none of them runs: the
player cannot pick an item up, the tower's helpers give nothing.

**The reference** (its interpreter's `add_item`): the bag too full for
`count` more (`max_bag_item_count`), it says Studio's text 41, 7 ("Too
bad! There is no more room for…") and gives nothing; else it plays the
item's jingle (a TM's, a key item's, a berry's, an item's), says its text
41, `text_id` ("Lyra found Stardust!"), puts the items in the bag and,
unless `no_delete`, deletes the event for good; then the list waits 2
ticks. The item's name (its plural past one) stands in `\c[color]` (11),
then `\c[10]`; a TM's or HM's text is 3 (given) or 6 (found), with its
move's name in the same color. Its system header (`:[windowskin=m_18]:`)
shows no speaker.

| Studio | Words |
|---|---|
| `pick_item(id, count = 1, no_delete = false)` | `add_item(id, no_delete, {text_id 4, count})` |
| `give_item(id, count = 1)` | `add_item(id, true, {text_id 1 for a key item, else 0, count})` |
| `add_item(id, no_delete = false, text_id: 4, no_space_text_id: 7, color: 11, count: 1)` | the reference's, above; `id` a symbol or Studio's number of the item |
| `$bag.add_item(id, n = 1)`, `remove_item(id, n = 999)` | `bag.add_item()`, `bag.remove_item()` (as many as there are, if fewer): the bag changed, nothing said, no jingle |
| `$bag.contain_item?(id)`, `has_item?(id)`, `item_quantity(id)` | `bag.contain_item()`, `bag.has_item()`, `bag.item_quantity()` |

**The message** is said once the script ends (`say_after`), as the
reference's interpreter shows it: by then the item is in the bag and the
ball gone. It is Studio's line read as the reference reads it, in the
language shown: `[VAR TRNAME(0000)]` the player's name, `[VAR ITEM2(000n)]`
the item's, `[VAR MOVE(0002)]` the move's, `[VAR 1402(0001)]` the count
and a space (the reference's own replacement: "Lyra trouve 1 Poussière
Étoile !"); every other `[VAR …]` out, as the reference cleans them. It is
said with no speaker, as the engine's `[give]` narrates. The jingle is the
engine's: the bag's `given` signal, which Studio's sounds config already
feeds (`receiveItem`, `receiveKeyItem`). A berry's (`receiveBerry`) and a
TM's (the reference's own file, not in Studio's config) are later: they
play an item's.

**What the game needs from the project**, read at import, never at play
time (the sample has no Studio file):

- **Its items**: the data importer (`import_data.gd`) writes each of
  Studio's items as the engine's (`res://items/<id>.tres`), its name,
  plural and description as keys (`item.<id>.name`…) whose words go in the
  data translations, its icon copied to `graphics/icons/`; Studio's number
  of each kept (`data.number`), for a script naming an item by it.
- **How many of an item**: the engine keeps one of an item not consumed
  (a bike, a key); Studio's only limit is the bag's (99), and the sample
  hands out eleven intriguing stones, not consumed, then counts them for a
  quest. Items gain `stacks`: one not consumed is kept once unless it
  stacks; every Studio item stacks.
- **The lines of text file 41** those words say (0, 1, 3, 4, 6, 7), as the
  messages' keys (`dialogs.100041.<n>`); `[VAR 1402(0001)]` kept as
  `{count_1}`, the only code the reference fills there, the others as every
  message's.

**Studio's colors at play time**: the item's name stands in color 11 of
Studio's palette (`graphics/windowskins/_colors.png`), which only the
importer reads today. The dialogue config gains `colors` (hex, by number:
a game's numbered text colors), the maps importer writes Studio's palette
there; without one, the name shows in the text's color.

**Better than the reference**: none needed so far. Its message, its
deletion, its wait stay as they are. In passing, the importer read a
Studio code of digits with an argument (`[VAR 1900(0001)]`, a Korean
particle) as a placeholder, shown as written (`{1900_1}`, 25 lines of the
sample): such a code now shows nothing, as without an argument.

**Checked** on the sample: every `pick_item` ball of the maps taken, the
item counted in the bag, the event gone and still gone after a save and a
load, its message in French with the name in color; a gift (`give_item`)
twice in a row; the bag full (a config of 1) saying Studio's text 7 and
the ball staying.

## Quests (step 8)

Studio's scripts call `$quests` by Studio's numbers (each quest's metadata `studio_number`); the
word `quests` (`studio_quest_words.gd`) finds the quest of that number,
logged if none, and calls the engine's quests (feature 7). An objective is
named by its kind and its first argument (the NPC, Studio's number of a
custom objective), and counts only while shown and its quest active.

| Studio | Words |
|---|---|
| `$quests.start(n)` | `quests.start(n)`: false if unknown, active or finished |
| `$quests.speak_to_npc(n, npc)`, `beat_npc(n, npc)` | the same: the objective done, one more beaten |
| `$quests.complete_custom_objective(n, i)` | the same: false if done already |
| `$quests.show_goal(n, i)`, `goal_shown?(n, i)` | `quests.show_goal()`, `quests.goal_shown()` |
| `$quests.fail_quest(n)`, `finished?(n)`, `failed?(n)` | `quests.fail_quest()`, `quests.finished()`, `quests.failed()` |
| `$quests.get_earnings(n)`, `earnings_got?(n)` | `quests.get_earnings()`, `quests.earnings_got()`: once |
| `$quests.check_up_signal` | `quests.check_up_signal()`: the banners waiting shown, if the map shows |

**The reference** finishes its quests and shows their banners only when a
script calls `check_up_signal`; the engine finishes a quest the moment its
last objective is done and shows its banner as soon as the map shows, so
that word only shows now what still waits (`Wildgrass.quests.check_up()`). A Pokémon to catch asked with a minimum or maximum
level counts both bounds, where the reference leaves them out.

## The Studio importer

A script command (355 and its 655 lines), a script condition, a route's
script step:

1. **The project's script**, if it has one: `res://studio/scripts/`,
   one file per Ruby script, `<hash>.gd`, the hash the first 12 hex of the
   SHA-1 of its Ruby. It is a real GDScript file extending Studio's context,
   its Ruby in a comment at its top, with `func run() -> void:` (a script,
   a route's step) or `func check():` returning the condition: written in
   the Godot editor, with its completion. The importer takes that
   function's body.
2. Else the Ruby is kept (a raw command, a condition not read, a step's
   `original`) and reported; the importer writes its file in
   `res://studio/scripts/to_translate/`, its body `pass` (or `false`), its
   Ruby quoted with each module's name as `<module>`, for a developer to
   fill and move up a folder. At play time the raw script or condition
   names that file; a route's step says its Ruby.

The project's script context is Studio's: a Studio project gets it when
the layer is installed; a game imported once from Studio names it in its
settings (the importer says so).

The sample's scripts are all written by hand (feature 22b), with credit
to their authors.

## Not changed

Feature 21's condition kinds (`PLAYER_SEEN`…) stay: the inspector's way
without code; `sees_player()` and `player_spotted()` call the same engine
function. The Studio importer writes scripts in their place.

## Decided

1. `gv(26)` and `set_gv(26, 3)` for `gv[26]`.
2. One script context per project, a game extending it for its own words.
3. Translations: one `.gd` file per Ruby script in `res://studio/scripts/`,
   named by a hash of its Ruby.
4. Scripts only as text (`source`), no "function of a game script"
   reference: one way to write them; a script may call the game's own
   autoloads.

## In steps

1. `WgEventScript`, `SCRIPT` conditions, `CALL` steps; `WgScriptContext`
   and its first words; the setting; compile errors located.
2. Studio's context and its first words; the importer's translation and
   the project's translations; the conditions read so far written as
   GDScript.
3. Then each feature adds its words (the party next, and the tower's team
   choice written by hand in the sample).
4. Characters lifted and the view nudged: the look and shadow offsets,
   the view scrolled by pixels, the followers' line; their Studio words.
5. Sheets animated, characters led, paths found; their Studio words.
6. Emotions over characters: Studio's particles (`Particles.dat`).
7. Items found and given: Studio's `pick_item`, `give_item`, `add_item`
   and its bag's words; numbered text colors.
8. Quests: Studio's `$quests` by number.

## Tests

Scripts built by the tests. Covered (step 1): a list's script with the
engine's words (flags, values, local switches, characters, the player);
the list waiting for a script that waits, and its scripts sharing their
memory; a script that does not compile logged once with its place and
skipped, in a list and in a condition; a condition's answer, true, false,
or neither (logged); seeing the player in a condition; the project's
context giving its own words, a wrong one logged; a route step's script,
and a step not translated reported. Step 2: each translation rule, in a
condition and in a script; what stays raw; the project's translation
winning, a file to translate written once and kept; each of Studio's
words run (variables, switches, characters from their map's origin, local
switches of a map by its number, the detections, events deleted for good
and still deleted when their map is built again, text variables); the
Studio layer naming its context, unless the game names one. Step 5: a
sheet animation's cells and ticks, a count, its last cell held, back to
the first, for ever; a route and a list waiting for a sheet; a walker led
into the cell its leader left, late, put with its leader, let go; a path
round a wall waited for, the reference's way, its radius, searched again
then given up, searched again when blocked, toward a walker moving,
running, steered by the hook; waiting for one character's moves; Studio's
words for all of these and their translation. Step 8: a quest started, its
objectives done by number, its earnings got once; one failed, an objective
of another quest, hidden or of a quest not active refused; a number no
quest has logged.
