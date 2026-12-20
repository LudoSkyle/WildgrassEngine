# Feature 47 — Move animations in battle

A move used in battle plays its animation between "{pokemon} used
{move}!" and its damage: what the reference does, what the engine has
lacked since feature 33 put it aside, and how a game maker gives each move
its own. The same tool then plays the other battle animations the engine
does not show yet (statuses, stat changes, weathers, a few effects).

## What the reference does

### Two systems, one after the other

**Scripted animations.** Code in the reference, not data of a project:
19 files each build one move's animation from small steps (create a
sprite, move it, scale it, tint it, play a sound, wait, run steps in
parallel, dispose the sprite) and register it under the move's symbol and
a *reason* (only `first_use` is ever used). Each is a pair: a part on the
user and a part on the target, started together; with several targets,
the target part is copied for each. A second table, by category and type,
would give a generic animation to the rest; nothing registers one. The 19:
Acid Armor, Acrobatics, Aerial Ace, Air Slash, Aqua Ring, Aqua Tail,
Assurance, Astonish, Avalanche, Karate Chop, Leech Seed, Poison Powder,
Psychic, Recover, Sleep Powder, Stun Spore, Tail Whip, Thunder Wave, Vine
Whip. Their sheets are in the project's `graphics/animations/`
(`hand-front-left`, `circle_particle`, `Circle-blurry-M-2`…), their sounds
in `audio/se/moves/`.

**RPG Maker's animation files**, for every other move:

- `Data/Animations.rxdata`: RPG Maker's animations (875 slots, 874 set),
  each a sheet of `graphics/animations/`, a hue, a position, its frames
  and its timings.
- Two tables in `Data/`, by the move's Studio number: the animation played
  on the user (243 moves, no default) and the one played on the target
  (652 moves, **default 1** for any other).
- The user's animation plays on the user's picture, **then** the target's
  on the **first target only**, one after the other, the battle waiting.
- A frame lasts 3 frames of 60: **20 frames a second**.
- A frame shows up to 16 cells. Each cell: a pattern of the sheet (5
  columns of 192 × 192), x and y (halved: the files were drawn for
  640 × 480), zoom (/ 200), angle, mirror, opacity, blending (normal, add,
  subtract). The 16th cell moves the Pokémon's own picture instead
  (offset, zoom): 61 animations use it.
- Position: above the picture (y − h/8), on it, below it (y + h/8), or on
  the screen at (160, 136).
- Played by a foe's Pokémon, the animation is reversed: each offset turned
  through the picture (the screen's (160, 110) for a screen animation).
  Its name can change that: `R…/` turns the cells too (angle + 180), `M…/`
  mirrors them, `N…/` never reverses.
- The hue turns the sheet's colours by a shader; 190 of the animations
  moves use have one (141 sheet and hue pairs).
- Timings, at a frame: a sound (volume, pitch), a flash of the picture
  (colour, frames × 2), of the screen, or the picture hidden that long. A
  condition (hit, missed) is always "hit" in battle.

### When it plays

In the move's procedure, after the accuracy and what follows it, **before
the damage**:

- Not for a status move none of whose statuses or stages can apply.
- Again for each blow after the first of a move that strikes several
  (two-hit and multi-hit moves, Beat Up, Dragon Darts).
- A two-turn move's first turn plays none.
- First the scripted animation of the move, else the generic one (none),
  else the tables by number.
- Around it every bar and the party balls go away; after it the bars of
  the user and its targets come back.

### The option

`show_animation`, Studio's `battle_animation` (its options' order names
it), on by default; its words are Studio's lines 42:8 (name), 42:9 and
42:10 (on, off), 42:11 (description). It turns off:

- the move animations, both systems;
- the weather's animation as it starts (`show_weather_animation`);
- five fixed RPG Maker animations: flinch (476), Berserk Gene (475), Sand
  Spit (494), snow starting (495), strong winds (566);
- the doll's animated swap before its Pokémon's move (Substitute), done at
  once instead.

It leaves on: the status sheets, the stat sheets, the terrains'
animations, the weather shown again on its own (`start_weather_animation`),
Mega Evolution, the ball, the hit's blink and the HP gauge. Off, the
battle is complete: nothing but the waits change.

### The other battle animations

| What | Shown | Cut by the option |
|---|---|---|
| Status given | `animations/status/<status>.png`, a sheet of 9 × 8 to 16 × 15 cells in 1 to 1.2 s, the sound `moves/<status>`, then the looping tint | no |
| Stat changed | `stat_up` or `stat_down`, 12 × 10 cells of 200 × 200 at 0.75 in 1.5 s, its sound | no |
| Weather starting | rain: 120 drops (200 hard), each 1.5 s, the background darkened, `rain_battle`; sun, sandstorm, hail their own | yes |
| Terrain | each terrain's background animation | no |
| Flinch, Berserk Gene, Sand Spit, snow, strong winds | the RPG Maker animation of their number | yes |
| Items | the item's banner; no animation (Primal Orbs: the form change) | — |

### Time

- RPG Maker's: frames / 20 s. For each move of the Sample, its user's and
  target's together: 0.25 s at least, 0.75 s the median, 1.35 s for nine
  in ten, 3.25 s at most.
- Scripted: each camera move waits 0.4 s and its reset 0.3 s (no 3D
  camera in the Sample): Karate Chop 1.8 s, Recover about 1.6 s, Poison
  Powder 2.2 s.

### What it reads, what it makes

- Scripted: each use unpacks the stored animation again and makes its
  sprites (Karate Chop 21, Poison Powder 20), disposed at its end.
- RPG Maker's: `Animations.rxdata` (1.2 MB, all 874) read at the first
  move animation, kept; 16 sprites made for each part played, disposed
  after; each sheet kept in the picture cache.
- Rain: 120 or 200 sprites made as it starts.

### What the Sample gives

- `Data/Animations.rxdata` (1.2 MB) and its two tables; 162 files in
  `graphics/animations/` (14 MB), 88 sheets used by moves.
- Of its 728 moves: 615 have a target animation from the table, 37 only a
  user's (most user animations are 440, a lunge), and **76 are in no
  table: they play animation 1**, a hit on the target, as Pound does. The
  76 are newer moves: 28 physical, 29 special, 19 status (Hone Claws,
  King's Shield, Spiky Shield, Geomancy, the Z-moves…).
- 722 distinct animations used by moves, none empty. 100 sounds named, one
  missing (`Battle`); one animation has no sheet (flashes and sounds
  only); a few cells hold blending values outside 0–2 (taken as normal).
- `Data/Animations/*.dat` (8 files: `Particles`, `Shiny`, `charge`, the
  ball's): the animation editor's files; the reference's game never reads
  them (only its export and build tools). Not imported.
- The 19 scripted animations are not in the project: the import cannot
  read them.

### Mirage

Mirage has no battle yet; nothing to keep.

## What the engine does today

- Feature 33's decision 2 put them aside: "none at first (the reference's
  option 'battle animations off' plays a complete battle). Most of the
  reference's come from RPG Maker's animation files: playing them is a
  feature of its own." The engine plays the reference's battle with the
  option off.
- The logic writes `WgBattleEvent`s, the screen plays them on its clock
  (`ticked`, sped up by the fast key, stepped by `advance()` in tests). No
  event says a move is animated: "used" is a message.
- `stat`: its sound only; `status`: the bar and the looping tint; no
  sheet. The hit blinks and the gauge goes (BTL-055).
- BTL-092 shows the bars "as the reference's with its move animations
  off".
- The options skip `battle_animation`: designs 10 and 27 keep a note for
  it until the battles have something it sets.

## What the engine will do

### One format: a scene

A battle animation is a **scene** made in Godot's editor, its root a
`WgBattleAnimation` (`Node2D`) with an `AnimationPlayer`. Nothing new to
learn: sprites, particles, shaders and the animation timeline are
Godot's.

- **Where things are.** The root stands at the screen's origin: what is
  under it is placed on the screen. The engine puts its children `User`
  and `Target` (optional `Node2D`s) on the user's and target's anchors
  (where their pictures stand, any layout: single, double, triple) before
  the first frame: what is under them follows them. A child `Between` is
  kept on the line from the user to the target at the root's `between`
  (0 the user, 1 the target): a projectile is one key from 0 to 1.
- **The Pokémon themselves.** The root's `user_offset`, `user_scale`,
  `user_modulate`, `user_visible`, `user_flash` (a colour over the
  picture) and the same for `target_`, keyed like any property, move the
  real pictures while it plays; they are put back at its end.
- **Sounds and flashes.** Keyed calls: `sound(name, volume, pitch)` plays
  through the audio service (the effects' volume option applies);
  `flash(color, seconds)` flashes the screen.
- **The foe's side.** It plays its animation `foe` when the user is a
  foe's, else `player` with `User`, `Target` and `Between` flipped
  (`scale.x = -1`).
- **Several targets.** One instance per target, together; the user's part
  (`User`, `user_*`) plays in the first only (Q5).
- **Its end.** When its animation ends; then it is freed.

The engine ships none (no assets). Without one, nothing plays and the
battle goes on as today.

### A move's animation

By convention, under the `battle` config's `animations` folder
(default `res://animations/battle`), for a move of id `fire_punch`:

1. `moves/fire_punch.tscn`;
2. else `moves/<category>_<type>.tscn` (`physical_fire`), the reference's
   generic table;
3. else `moves/<category>.tscn` (`physical`, `special`, `status`);
4. else none.

A two-turn move's first turn plays `moves/<id>_charge.tscn` if there is
one (the reference: none). The same folder holds the others:
`statuses/<status>.tscn`, `stats/rise.tscn` and `stats/fall.tscn`,
`weathers/<weather>.tscn`, `terrains/<terrain>.tscn`,
`effects/<effect>.tscn` (`flinch`, `berserk_gene`, `sand_spit`…). A file
is looked for when first needed (`ResourceLoader.exists`), never by
listing the folder; the answer is kept for the battle.

### The event

A new event kind, `animation`: `battler` the user, `what` the move's id
(or the effect's), `values` `{targets, part}` (`part` `charge` for a first
turn). The logic writes it at the reference's place (after the accuracy
and its effects, before the damage; for each blow after the first;
none for a status move with nothing to apply), **whatever the option**:
the logic knows no option, its events and draws stay the same. The
screen decides to play it.

Its cost: `_play`'s look-aheads (`_words_at`, `sent_with_words`,
`_last_faint`, `_experiences`) must step over it, and the tests that
compare a whole list of events (most of the 124 files reading `.events`
look for a kind) gain one line each.

### Playing it

In a new helper, `battle_screen_animation.gd` (`battle_screen.gd` has 968
lines of its 1000, and the rotation battles' session works in it):

1. The option off, or no file: nothing, at once.
2. Else every bar and the party balls go (the reference's), the scene is
   instanced per target, its `AnimationPlayer` stepped by the screen's
   `ticked` (manual process mode: the fast key speeds it, tests step it
   with `advance()`), its keyed pictures applied each tick.
3. At its end: the instances freed, the pictures as before, the bars of
   the user and its targets back (BTL-092 changes for the option on).

As a turn's events come, the screen asks for the threaded load of each
animation they name (`ResourceLoader.load_threaded_request`): it is read
while the messages before it are written. The scenes stay in a cache for
the battle, dropped as the screen closes.

### The option

`battle_animation`, added by `options.add_battle_animation_option(battles)`
as `battle_style` is: on or off, **on** by default (the reference's), the
keys `wg.options.battle_animation`, `wg.options.battle_animation_help`,
`wg.options.on`, `wg.options.off` (the Sample's words: Studio's 42:8 to
42:11). It sets `battles.shows_animations`, which the screen reads. Off,
it cuts what the reference's cuts (the moves', the weathers' as they
start, the effects'); statuses, stat changes and terrains play anyway
(Q6). Studio's order already names it: it shows once added. That pull
request removes the notes of designs 10 and 27.

### The Studio module

At import, `studio/studio_animations.gd` translates the project's files
into the engine's format, into the game's folder, so that a game without
`studio/` plays them as they are:

- one `moves/<id>.tscn` for each move the tables name: the user's
  animation then the target's, in one `AnimationPlayer` animation, each
  frame a discrete key every 0.05 s; `player` and `foe` (reversed by the
  reference's rules, the name's flags included) as two animations;
- the cells as up to 16 `Sprite2D` per part, made once in the scene,
  their keys the cell's pattern (region), place, zoom, angle, mirror,
  opacity; the 16th cell as `user_*` or `target_*` keys;
- the blending and the hue by three shaders of the module (normal, add,
  subtract, the hue a uniform), one material per sheet and hue shared by
  the scene's sprites;
- the timings as `sound()`, `target_flash` keys, `flash()`,
  `target_visible` keys;
- the sheets copied to the game's `graphics/animations/` (the sounds come
  with the project's);
- the 76 moves no table names: Q3; the 19 scripted: Q4;
- later (pull request 4): the five fixed ones as `effects/…`, the status
  and stat sheets, the weathers' and terrains' animations rebuilt as
  scenes (rain as one particles node, not 200 sprites).

The engine has no "if Studio": the module only writes files where the
convention looks.

### How it reads and keeps its resources

| | The reference | The engine |
|---|---|---|
| Opening the battle | nothing | nothing (the screen opens at once) |
| A move's data | all 874 animations at the first one (1.2 MB), kept | its own scene, read in the background during the turn's messages, kept for the battle |
| Each play | 16 sprites per part (scripted: 20–40), made and disposed | one instance per target, made once, freed at its end; no node made while it plays |
| Sheets | kept in the picture cache | textures shared by the scenes, freed with the last one using them |
| Rain | 120–200 sprites | one particles node |
| Closing the battle | the data kept | the cache dropped: nothing left |

### Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `battle` config `animations` | `res://animations/battle` | the folder the import writes | none yet |
| option `battle_animation` | on | in Studio's order, on | — |
| `moves/<category>_<type>.tscn`, `<category>.tscn` | none | none (the reference registers none) | — |

## Tests

- **Logic:** the event's place (after the accuracy, before `hp`); none for
  a status move with nothing to apply; one per blow after the first; the
  `charge` part; the same draws and results as before.
- **Screen:** off: no wait; on: it waits the animation's length, the bars
  gone then the user's and the targets' back; the fast key; `foe` or the
  flip; the user's part once with two targets; the pictures put back; the
  sound through the audio service; the fallbacks in order; a missing file:
  nothing; no node made between its first frame and its last; the cache
  empty after closing, no leak.
- **Studio:** on small hand-written files: each cell's numbers (halved,
  zoom / 200, angle, mirror, opacity, blending), the four positions, the
  reversal and its three flags, the hue, each timing, the 16th cell, the
  default of the target table.
- Mutation as always.
- **Sample:** a judge `animations` (`.gd` writes, for each move, its
  scene, its length, its sheets, sounds and keys; `.py` reads
  `Animations.rxdata` and the tables): "disagreeing: 0". `play.gd` counts
  frames: its battles run with `battle_animation` off in its test options,
  so its counts stay, plus one scenario with it on. `smooth` on a battle
  with Surf (33 frames).

## Pull requests

1. **Engine:** the `animation` event, `WgBattleAnimation`, the screen's
   helper, the folder's convention and fallbacks, the threaded load and
   cache, the option; spec (BTL-092 and new requirements), wiki page
   "Battle animations", the notes of designs 10 and 27 removed. Touches
   `battle_screen.gd` only to call the helper: the coordinator orders it
   with the rotation battles.
2. **Studio:** the RPG Maker animations of moves, the sheets copied; the
   Sample branch and its `animations` judge.
3. **Engine:** statuses and stat changes (the `status` and `stat` events
   play `statuses/` and `stats/`), the effects' `animation` events
   (flinch, Berserk Gene, Sand Spit, snow, strong winds), weathers and
   terrains.
4. **Studio:** the scenes of pull request 3 from the project's sheets and
   the five fixed animations; then the 19 scripted animations (Q4).

## Questions

**Q1 — The format and its tool.** (a) A Godot scene with an
`AnimationPlayer`, made in Godot's editor; Studio's animations translated
into it at import, editable after. (b) The engine's own format of frames
and cells, as RPG Maker's, with an editor to write. (c) Studio's file read
as the game plays: refused, it makes Studio a dependency.
**Recommended: (a)**, one format, Godot's tool, nothing to build.

**Q2 — Linking a move to its animation.** (a) By convention,
`animations/battle/moves/<id>.tscn`, with the fallbacks by category and
type. (b) A field on each move pointing to its scene. **Recommended:
(a)**: nothing to fill for each of 728 moves, nothing read with the moves'
data; a game wanting one scene for several moves uses the fallbacks.

**Q3 — The 76 moves no table names.** The reference plays its animation 1
(a hit on the target) for all of them, Hone Claws and the shields
included. (a) As the reference. (b) None for the 76. (c) Animation 1 for
the 57 damaging ones, none for the 19 status moves. **Recommended: (c)**:
a punch on the foe for a move on oneself is the reference's mistake.

**Q4 — The 19 scripted animations.** (a) Rebuilt by hand in the Studio
module (as the Mega Evolution's is), from the project's sheets and sounds,
identical, in the last pull request. (b) The tables' RPG Maker animation
for those 19 too (Karate Chop's exists). **Recommended: (a)**: the Sample
shows what the reference shows.

**Q5 — A move on several targets.** (a) Its animation on each target
together (the reference's scripted ones). (b) On the first target only
(its RPG Maker ones: all the Sample's moves but 19). **Recommended:
(a)**: Earthquake in a double shows on both foes.

**Q6 — What the option cuts.** (a) As the reference: moves, weathers
starting, the five effects; statuses, stat changes and terrains always
play. (b) Everything above. **Recommended: (a)**, and the status and stat
sheets, which the engine never showed, come with pull request 3.

## Not here

- The doll's animated swap before its Pokémon's move: the engine swaps
  the picture at once, as the reference with the option off.
- Contests' move animations (the reference uses the same ones): with
  contests.
- A 3D camera.
