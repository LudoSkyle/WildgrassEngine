# Feature 47 — Animations in battle

A move used in battle plays its animation between "{pokemon} used
{move}!" and its damage. Feature 33 set these animations aside. This
design says what the reference does and how the engine plays them, as
Studio does: a game maker drops an animation sheet into the animations
folder, names it in a table, and it plays. The same tool then plays the other battle
animations the engine does not show yet: statuses, stat changes,
weathers, terrains and a few effects. The owner answered its questions on
20/12; their answers are written in.

## What the reference does

### Two systems, one after the other

**Scripted animations.** Code in the reference, not data of a project.
19 files each build one move's animation from small steps: create a
sprite, move it, scale it, tint it, play a sound, wait, run steps in
parallel, dispose the sprite. Each animation is registered under the
move's symbol and a *reason*; only `first_use` is ever used. Each is a
pair: a part on the user and a part on the target, started together;
with several targets, the target part is copied for each. A second
table, by category and type, would give a generic animation to the other
moves; nothing registers one. The 19 moves:

Acid Armor, Acrobatics, Aerial Ace, Air Slash, Aqua Ring, Aqua Tail,
Assurance, Astonish, Avalanche, Karate Chop, Leech Seed, Poison Powder,
Psychic, Recover, Sleep Powder, Stun Spore, Tail Whip, Thunder Wave, Vine
Whip.

Their sheets are in the project's `graphics/animations/`
(`hand-front-left`, `circle_particle`, `Circle-blurry-M-2`…), their
sounds in `audio/se/moves/`.

**RPG Maker's animation files**, for every other move.

The files:

- `Data/Animations.rxdata` holds RPG Maker's animations: 875 slots, 874
  set. Each has a sheet of `graphics/animations/`, a hue, a position, its
  frames and its timings.
- Two tables in `Data/`, by the move's Studio number, give the animation
  played on the user (243 moves, no default) and the one played on the
  target (652 moves, **default 1** for any other).

How it plays:

- The user's animation plays on the user's picture, **then** the target's
  plays on the **first target only**, one after the other. The battle
  waits for both.
- A frame lasts 3 frames of 60: **20 frames a second**.
- A frame shows up to 16 cells. Each cell has:
  - a pattern of the sheet (5 columns of 192 × 192);
  - x and y, halved because the files were drawn for 640 × 480;
  - a zoom (/ 200), an angle, a mirror flag and an opacity;
  - a blending: normal, add or subtract.
- The 16th cell moves the Pokémon's own picture instead (offset, zoom);
  61 animations use it.
- The position puts it above the picture (y − h/8), on it, below it
  (y + h/8), or on the screen at (160, 136).
- When a foe's Pokémon plays it, the animation is reversed: each offset
  is turned through the picture (through the screen's (160, 110) for a
  screen animation). Its name can change that:
  - `R…/` turns the cells too (angle + 180);
  - `M…/` mirrors them;
  - `N…/` never reverses.
- The hue turns the sheet's colours by a shader. 190 of the animations
  that moves use have a hue: 141 sheet and hue pairs.
- Timings fire at a frame. Each can play a sound (volume, pitch), flash
  the picture (colour, frames × 2), flash the screen, or hide the picture
  that long. A timing's condition (hit, missed) is always "hit" in
  battle.

### When it plays

The move's procedure plays it after the accuracy and what follows it,
**before the damage**:

- Not for a status move none of whose statuses or stages can apply.
- Again for each blow after the first of a move that strikes several
  times: two-hit and multi-hit moves, Beat Up, Dragon Darts.
- Not on a two-turn move's first turn.
- It looks for the move's scripted animation first, then the generic one
  (none exist), then the tables by number.
- During it, every bar and the party balls go away. After it, the bars of
  the user and its targets come back.

### Its option

`show_animation` is Studio's `battle_animation` (Studio's options order
names it). It is on by default; its words are Studio's lines 42:8 to
42:11. Off, it cuts:

- the move animations, both systems;
- the weather's animation as the weather starts;
- five fixed RPG Maker animations: flinch (476), Berserk Gene (475), Sand
  Spit (494), snow starting (495), strong winds (566);
- the doll's animated swap before its Pokémon's move (Substitute), which
  is then done at once.

The status sheets, the stat sheets, the terrains' animations, Mega
Evolution and the ball play anyway. **The engine has no such option**
(Q6).

### The other battle animations

| What | Shown |
|---|---|
| Status given | `animations/status/<status>.png`, a sheet of 9 × 8 to 16 × 15 cells played in 1 to 1.2 s, the sound `moves/<status>`, then the looping tint |
| Stat changed | `stat_up` or `stat_down`: 12 × 10 cells of 200 × 200 at zoom 0.75, in 1.5 s, with its sound |
| Weather starting | rain: 120 drops (200 for hard rain), each 1.5 s, the background darkened, the sound `rain_battle`; sun, sandstorm and hail have their own |
| Terrain | each terrain's background animation |
| Flinch, Berserk Gene, Sand Spit, snow, strong winds | the RPG Maker animation of their number |
| Items | the item's banner, no animation (Primal Orbs show the form change) |

### Time

- RPG Maker's animations take their frames / 20 s. For one move of the
  Sample, user's and target's together: 0.25 s at least, 0.75 s the
  median, 1.35 s for nine moves in ten, 3.25 s at most.
- The scripted ones: each camera move waits 0.4 s and its reset 0.3 s
  (the Sample has no 3D camera). Karate Chop takes 1.8 s, Recover about
  1.6 s, Poison Powder 2.2 s.

### What it reads, what it makes

- A scripted animation unpacks its stored steps again at each use and
  makes its sprites (21 for Karate Chop, 20 for Poison Powder), disposed
  at its end.
- RPG Maker's: `Animations.rxdata` (1.2 MB, all 874 animations) is read
  at the first move animation and kept. Each part played makes 16
  sprites, disposed after. Each sheet is kept in the picture cache.
- Rain makes 120 or 200 sprites as it starts.

### What the Sample gives

- Files:
  - `Data/Animations.rxdata` (1.2 MB) and its two tables;
  - 162 files in `graphics/animations/` (14 MB), of which moves use 88
    sheets.
- Of its 728 moves:
  - 615 have a target animation from the table;
  - 37 have only a user's (most user animations are 440, a lunge);
  - **76 are in no table and play animation 1**, a hit on the target, as
    Pound does. They are newer moves: 28 physical, 29 special and 19
    status (Hone Claws, King's Shield, Geomancy, the Z-moves…). The
    appendix lists them.
- Data quirks:
  - moves use 722 distinct animations, none empty;
  - 100 sounds are named, one is missing (`Battle`);
  - one animation has no sheet, only flashes and sounds;
  - a few cells hold blending values outside 0–2 (played as normal).
- `Data/Animations/*.dat` (8 files: `Particles`, `Shiny`, `charge` and
  the ball's) are the animation editor's files. The reference's game
  never reads them (only its export and build tools), so they are not
  imported.
- The 19 scripted animations are not in the project: no import can read
  them.

### Mirage

Mirage has no battle yet, so nothing to keep.

## What people share

Fan-game makers share animation sheets (PNG, with their sounds), and
data files of RPG Maker's model that existing engines read. As Studio,
the engine takes a sheet as it is: dropped in the folder, named in the
table.

## What the engine does (pull request 1)

Pull request 1 built the core; the spec states it (BTL-220 to BTL-226,
and BTL-092 for the bars) and the wiki page "Animate moves in battle"
shows how to use it:

- `WgBattleAnimation`, a sheet read as one (`from_sheet()`, 192 × 192
  cells, 20 a second, up to its last cell drawn) or a full form: cells
  with their four focuses, three anchors, four reverse modes, hue,
  blending, the −1 and −2 picture cells, and timings;
- `WgBattleAnimationScene`, the exception, played on the screen's clock;
- the `battle_animations` config with its `moves` rows (`user`,
  `target`, `charge`, `sound`);
- the `animation` event, written by the procedures after the accuracy,
  again before each later blow, never for a status move with nothing to
  apply, `charge` on a two-turn move's first turn;
- the screen's helper `battle_screen_animation.gd` and its player
  `battle_animation_player.gd`: the files loaded on a thread as the
  turn's events arrive, kept for the battle, the bars gone meanwhile.

What is left below is for pull requests 2 to 5.

## What is left

### The table

One config, `battle_animations` (`config/battle_animations.tres` or
`.json`, like every config), links each thing to its files.

- `moves`: by move id, `user`, `target` and optional `charge` (a two-turn
  move's first turn; the reference plays none). Each names a file of the
  animations folder: a sheet (`.png`), a full form (`.tres`) or a scene
  (`.tscn`); or nothing. `sound`, also optional, names a sound played
  as the move's animation starts (a sheet has none of its own).
- `statuses`: by status. `stats`: `rise` and `fall`. `weathers`,
  `terrains` and `effects` (`flinch`, `berserk_gene`, `sand_spit`,
  `snow`, `strong_winds`): each by its id.

A move with no row plays nothing. There are no fallbacks by category or
type: the reference registers none (Q3). The Studio import fills the
table and a game maker edits it by hand, in the inspector or the JSON.

How a move plays:

- First its user's animation, then its target's, as the reference.
- The target's plays on each target together (Q5). With several
  targets, the user's part plays once.

### The Studio import

Studio stays a module: the engine reads only its own files. At the
project's import, `studio/studio_animations.gd`:

- writes each animation moves use as a full form,
  `graphics/animations/<number>_<name>.tres`, next to its sheet (the
  sheets copied, the sounds coming with the project's):
  - the name's flags become `reverse`, the position `anchor` (or the
    `screen` focus);
  - the 16th cell becomes a −1 or −2 cell, the timings `timings`;
- fills `moves` from the two tables. Of the 76 moves the tables don't
  name, the 57 damaging ones get animation 1 as their target's; the 19
  status moves get none (Q3).

There is no editor for full forms (Q8).

### Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `battle_animations` config | empty: no animation | filled by the import | none yet |
| A sheet's cells | 192 × 192, 20 a second | the same | — |
| `WgBattleAnimation.fps` | 20 | 20 | — |
| `WgBattleAnimation.cell_size` | 192 × 192 | 192 × 192 | — |
| `WgBattleAnimation.reverse` | `turn` | from the name's flags | — |

## Tests

- **Studio:** on small hand-written files: the cells' numbers (halved,
  zoom / 200), the positions, the flags, the hue, the 16th cell, the
  timings, the table's default, and the 57/19 rule.
- Mutation as always.
- **Sample:**
  - a judge `animations`: the `.gd` writes each move's table row and, for
    each file, its sheet, frames, cells and timings; the `.py` reads
    `Animations.rxdata` and the tables and compares. It must say
    "disagreeing: 0".
  - `play.gd` counts frames, and its battles now play their animations:
    its expected counts are updated in the Sample branch of pull request 2.
  - `smooth` on a battle with Surf (33 frames).

## Pull requests

1. **Done.** **Engine:** sheets and `WgBattleAnimation` with their player, the
   `WgBattleAnimationScene` exception, the `battle_animations` config
   (`moves`), the `animation` event, the screen's helper, and the
   threaded load and cache. Spec (BTL-092 and new requirements) and a
   wiki page, "Battle animations". It touches `battle_screen.gd` only to
   call the helper; if a piece of it must move out to make room, it moves
   in this pull request.
2. **Studio:** the reference's move animations and the table, with the
   sheets copied. The Sample branch, its
   `animations` judge and `play.gd`'s counts.
3. **Engine:** statuses and stat changes (the `status` and `stat` events
   play the table's `statuses` and `stats`), the effects' `animation`
   events, weathers and terrains.
4. **Studio:** the status and stat sheets as full forms, the five
   fixed animations, and the weathers' and terrains' animations rebuilt
   as scenes (rain as one particles node).
5. **Studio:** the 19 scripted animations, rebuilt identical as scenes
   from the project's sheets and sounds, last (Q4).

## Questions

**Q1 — The format. Chosen by the owner, 20/12:** the norm is an
animation file, a texture sheet animated cell by cell as the reference's
(pattern, place, zoom, angle, opacity, blending, sound, flash), played by
the engine with no scene to make. A file shared for the reference comes
in without anything rewritten. A Godot scene or code stays possible for
an animation apart (the 19), but it is not the usual way. In the owner's
words: as simple as possible for game makers; people share animation
files, not code; every engine works that way.

**Q2 — The link. Chosen by the owner, 20/12:** a table, as the
reference's: for each move, the user's animation and the target's. The
Studio import fills it; a game maker edits it by hand.

**Q3 — The moves without an animation. Chosen by the owner, 20/12:** the
generic hit (animation 1) only for the 57 damaging moves that no table
names, nothing for the 19 status moves. The appendix lists the 76 so the
owner can look for animations for them.

**Q4 — The 19 scripted animations. Chosen by the owner, 20/12:** rebuilt
identical, in the last pull request.

**Q5 — Several targets. Chosen by the owner, 20/12:** the animation
plays on each target.

**Q6 — An option. Chosen by the owner, 20/12:** none. The animations
always play. The status and stat sheets come all the same (pull requests
3 and 4).

**Q7 — Other engines' packs. Chosen by the owner, 20/12:** no import of
other engines' packs. The gesture is Studio's: drop a sheet into the
animations folder, name it in the table, and it plays. The engine cuts a
sheet by the reference's rule (192 × 192 cells); the full form stays what
the Studio import writes; a scene stays possible for an animation apart.

**Q8 — An editor. Chosen by the owner, 20/12:** none now.

## Not here

- The doll's animated swap before its Pokémon's move: the engine swaps
  the picture at once.
- Contests' move animations (the reference uses the same files): with
  contests.
- A 3D camera.

## Appendix: the 76 moves no table names

The 57 damaging ones get the generic hit, the 19 status ones none (Q3).
Names in English and French, as the Sample's texts.

| Number | Id | Category | English | French |
|---|---|---|---|---|
| 500 | `stored_power` | special | Stored Power | Force Ajoutée |
| 559 | `fusion_bolt` | physical | Fusion Bolt | Éclair Croix |
| 622 | `breakneck_blitz` | physical | Breakneck Blitz | Turbo-Charge Bulldozer |
| 623 | `breakneck_blitz2` | special | Breakneck Blitz | Turbo-Charge Bulldozer |
| 624 | `all_out_pummeling` | physical | All-Out Pummeling | Combo Hyper-Furie |
| 625 | `all_out_pummeling2` | special | All-Out Pummeling | Combo Hyper-Furie |
| 626 | `supersonic_skystrike` | physical | Supersonic Skystrike | Piqué Supersonique |
| 627 | `supersonic_skystrike2` | special | Supersonic Skystrike | Piqué Supersonique |
| 628 | `acid_downpour` | physical | Acid Downpour | Déluge Causti-Toxique |
| 629 | `acid_downpour2` | special | Acid Downpour | Déluge Causti-Toxique |
| 630 | `tectonic_rage` | physical | Tectonic Rage | Éruption Géo-Sismique |
| 631 | `tectonic_rage2` | special | Tectonic Rage | Éruption Géo-Sismique |
| 632 | `continental_crush` | physical | Continental Crush | Apocalypse Gigalithique |
| 633 | `continental_crush2` | special | Continental Crush | Apocalypse Gigalithique |
| 634 | `savage_spin_out` | physical | Savage Spin-Out | Cocon Fatal |
| 635 | `savage_spin_out2` | special | Savage Spin-Out | Cocon Fatal |
| 636 | `never_ending_nightmare` | physical | Never-Ending Nightmare | Appel des Ombres Éternelles |
| 637 | `never_ending_nightmare2` | special | Never-Ending Nightmare | Appel des Ombres Éternelles |
| 638 | `corkscrew_crash` | physical | Corkscrew Crash | Vrille Maximum |
| 639 | `corkscrew_crash2` | special | Corkscrew Crash | Vrille Maximum |
| 640 | `inferno_overdrive` | physical | Inferno Overdrive | Pyro-Explosion Cataclysmique |
| 641 | `inferno_overdrive2` | special | Inferno Overdrive | Pyro-Explosion Cataclysmique |
| 642 | `hydro_vortex` | physical | Hydro Vortex | Super Tourbillon Abyssal |
| 643 | `hydro_vortex2` | special | Hydro Vortex | Super Tourbillon Abyssal |
| 644 | `bloom_doom` | physical | Bloom Doom | Pétalexplosion Éblouissante |
| 645 | `bloom_doom2` | special | Bloom Doom | Pétalexplosion Éblouissante |
| 646 | `gigavolt_havoc` | physical | Gigavolt Havoc | Fulguro-Lance Gigavolt |
| 647 | `gigavolt_havoc2` | special | Gigavolt Havoc | Fulguro-Lance Gigavolt |
| 648 | `shattered_psyche` | physical | Shattered Psyche | Psycho-Pulvérisation EX |
| 649 | `shattered_psyche2` | special | Shattered Psyche | Psycho-Pulvérisation EX |
| 650 | `subzero_slammer` | physical | Subzero Slammer | Laser Cryogénique |
| 651 | `subzero_slammer2` | special | Subzero Slammer | Laser Cryogénique |
| 652 | `devastating_drake` | physical | Devastating Drake | Chaos Draconique |
| 653 | `devastating_drake2` | special | Devastating Drake | Chaos Draconique |
| 654 | `black_hole_eclipse` | physical | Black Hole Eclipse | Trou Noir des Ombres |
| 655 | `black_hole_eclipse2` | special | Black Hole Eclipse | Trou Noir des Ombres |
| 656 | `twinkle_tackle` | physical | Twinkle Tackle | Impact Choupinova |
| 657 | `twinkle_tackle2` | special | Twinkle Tackle | Impact Choupinova |
| 658 | `catastropika` | physical | Catastropika | Pikachute Foudroyante |
| 695 | `sinister_arrow_raid` | physical | Sinister Arrow Raid | Fureur des Plumes Spectrales |
| 696 | `malicious_moonsault` | physical | Malicious Moonsault | Dark Body Press |
| 697 | `oceanic_operetta` | special | Oceanic Operetta | Symphonie des Ondines |
| 698 | `guardian_of_alola` | special | Guardian of Alola | Colère du Gardien d’Alola |
| 699 | `soul_stealing_7_star_strike` | physical | Soul-Stealing 7-Star Strike | Fauche-Âme des Sept Étoiles |
| 700 | `stoked_sparksurfer` | special | Stoked Sparksurfer | Électro-Surf Survolté |
| 701 | `pulverizing_pancake` | physical | Pulverizing Pancake | Gare au Ronflex |
| 703 | `genesis_supernova` | special | Genesis Supernova | Supernova Originelle |
| 719 | `s10_000_000_volt_thunderbolt` | special | 10,000,000 Volt Thunderbolt | Giga-Tonnerre |
| 720 | `mind_blown` | special | Mind Blown | Caboche-Kaboum |
| 721 | `plasma_fists` | physical | Plasma Fists | Plasma Punch |
| 722 | `photon_geyser` | special | Photon Geyser | Photo-Geyser |
| 723 | `light_that_burns_the_sky` | special | Light That Burns the Sky | Apocalypsis Luminis |
| 724 | `searing_sunraze_smash` | physical | Searing Sunraze Smash | Hélio-Choc Dévastateur |
| 725 | `menacing_moonraze_maelstrom` | special | Menacing Moonraze Maelstrom | Rayons Séléno-Explosifs |
| 726 | `let_s_snuggle_forever` | physical | Let’s Snuggle Forever | Patati-Patattrape |
| 727 | `splintered_stormshards` | physical | Splintered Stormshards | Hurlement des Roches-Lames |
| 728 | `clangorous_soulblaze` | special | Clangorous Soulblaze | Dracacophonie Flamboyante |
| 468 | `hone_claws` | status | Hone Claws | Aiguisage |
| 561 | `mat_block` | status | Mat Block | Tatamigaeshi |
| 563 | `rototiller` | status | Rototiller | Fertilisation |
| 578 | `crafty_shield` | status | Crafty Shield | Vigilance |
| 579 | `flower_shield` | status | Flower Shield | Garde Florale |
| 588 | `king_s_shield` | status | King’s Shield | Bouclier Royal |
| 596 | `spiky_shield` | status | Spiky Shield | Pico-Défense |
| 601 | `geomancy` | status | Geomancy | Géo-Contrôle |
| 602 | `magnetic_flux` | status | Magnetic Flux | Magné-Contrôle |
| 607 | `hold_hands` | status | Hold Hands | Mains Jointes |
| 608 | `baby_doll_eyes` | status | Baby-Doll Eyes | Regard Touchant |
| 661 | `baneful_bunker` | status | Baneful Bunker | Blockhaus |
| 666 | `floral_healing` | status | Floral Healing | Soin Floral |
| 673 | `laser_focus` | status | Laser Focus | Affilage |
| 674 | `gear_up` | status | Gear Up | Engrenage |
| 685 | `purify` | status | Purify | Purification |
| 689 | `instruct` | status | Instruct | Sommation |
| 702 | `extreme_evoboost` | status | Extreme Evoboost | Neuf pour Un |
| 715 | `tearful_look` | status | Tearful Look | Larme à l’Œil |
