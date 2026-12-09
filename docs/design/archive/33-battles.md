# Feature 33 — Battles

Status: proposed. This page is the plan of the whole feature. Step 1 is
detailed here; each later step gets its detail on this page before it is
coded.

A wild Pokémon that comes out, or a trainer that sees the player, starts a
battle:
- turns, moves, damage, statuses;
- the screen and its menus;
- experience, catching, money;
- what happens on losing;
- trainers and their sight, doubles.

The battle replaces "A wild {name} appeared!", the engine's `start` since
feature 14.

The reference's behaviour is in three reports outside the repository:
- `~/.wg_work/rapport-combat-logique.md`: turns, formulas, effects,
  experience, catching, the battle's end;
- `~/.wg_work/rapport-combat-ecrans.md`: the scene, positions, durations,
  pictures, words;
- `~/.wg_work/rapport-combat-dresseurs.md`: trainers' data, the sample's
  fourteen trainers, how events start their battles.

## What the sample fights

| Where | What | Needs |
|---|---|---|
| Route, caves, water | wild Pokémon, one at a time; 2 of its 26 groups two at a time | steps 1–4, doubles (8) |
| Fishing, Rock Smash | wild Pokémon a tool brought out (feature 31) | step 2 |
| 10 events | `call_battle_wild(:rattata, 30)`, a kept Froslass (its HP kept between tries), two bugs together | steps 2, 8, 10 |
| Route: John, Lucie, Robin | trainers that see the player, walk up, fight; losing sends back to the centre | steps 7, 10 |
| Route: Gary | a battle the player may lose, a rematch | steps 7, 10 |
| Arena: 8 battles | singles; a chosen team of 2; a lone trainer fighting double; two trainers; an ally against one or two; a level cap (32); Mega Evolution; a battle script (Palbolsky's) | steps 7–11 |

## How it is built

- **The logic and the screen are apart.**
  - `WgBattle` (a `RefCounted`, no node) plays the turns.
  - It writes what happens as an ordered list of events: a message, HP
    going down, a faint, a stat change, a Pokémon sent out…
  - The screen only plays those events, and answers the logic's questions:
    the player's choice, who replaces a fainted Pokémon.
  - So a test plays a whole battle with no screen, and a judge plays the
    sample's battles headless.
- **Draws are seeded:** four generators, as the reference's, for damage,
  critical hits, accuracy and the rest. A test seeds them and knows every
  draw.
- **Effects:** what changes a battle is an effect on a holder:
  - a holder is a battler (its status, ability, held item, volatile
    effects), a position, a side, the field, the weather or the terrain;
  - each effect answers hooks, named as the reference's
    (`on_move_prevention_user`, `on_end_turn_event`, `mod1_multiplier`,
    `spd_modifier`…);
  - the logic asks every holder, in the reference's order.
  - Step 1 builds statuses on them already, so abilities, items and weather
    come later without changing the logic.
- **Moves' procedures:**
  - `WgMove.effect` names a procedure, the reference's names without
    `s_`: `basic`, `stat`, `self_stat`, `multi_hit`, `recoil`…
  - The Studio layer drops the `s_`.
  - A procedure the engine does not have yet is logged once by its name.
    With power, the move hits as `basic`; without, "But it failed!". The
    reference does nothing, silently.
  - A move's `statuses` keep their `chance`. As in the reference, it only
    picks one status among several (Tri Attack). Whether the added effect
    happens at all is `effect_chance`, one draw (0: always).
- **Words:** every message is a key, `wg.battle.*`.
  - A message about a Pokémon has three keys: the player's, a wild one's
    and a trainer's ("{name} fainted!", "The wild {name} fainted!", "The
    opposing {name} fainted!").
  - The Studio layer points them to Studio's line, +1 and +2, as the
    reference reads them.
- **Numbers:** the formulas' numbers live in a `battle` config, so a game
  can change them. The defaults are the reference's (decision 1):
  paralysis, burn and poison, critical hits, confusion, sleep, multi-hit,
  the run formula, experience, the payout table.
- **The party during a battle.** The battle works on battlers built from
  the party's Pokémon. At its end it writes back, as the reference:
  - HP, status, PP, held item, friendship, form;
  - experience, levels, moves and EVs are written as they come.
  - A level-capped battle (the arena's Marie) writes nothing back.
- **Evolution waits for the end.**
  - `Wildgrass.party.grow()` (feature 29) evolves at each level. Battles
    call it with `evolve := false` and keep the Pokémon that grew.
  - At the end, unless the battle was lost, they evolve as feature 29's
    (the screen, the moves).
- **Saving** is refused during a battle, as the menu is closed. Nothing of
  a battle is saved.

## The steps, one PR each

| # | Step | The sample after it |
|---|---|---|
| 1 | **The logic, one against one** (below) | nothing seen: tests only |
| 2 | **The engine's battle screen**, wild battles from steps and tools, running, switching, music | a step in the route's grass starts a battle in the engine's look; the player fights, runs, or loses |
| 3 | **Experience and the end**: experience and EVs, level-ups and moves learnt in battle, evolution after, friendship, losing (money, return point, a common event), the Pokédex's "fought" | Pokémon grow by fighting; losing sends the player back to the centre |
| 4 | **The bag in battle, catching** (after the event items' merge, which changes the bag): the bag's battle mode, healing items, X items, balls and the catch, the nickname, the boxes (a full party sends the Pokémon to a box; the PC's screen is its own feature) | the player catches a wild Pokémon |
| 5 | **The common procedures**: the 58 the sample uses for 2 moves or more (528 of its 728 moves): multi-hit, recoil, drain, two-turn moves, recharging, protection, binding, healing, one-hit KOs, weather and terrain moves… | most moves do what they say |
| 6 | **Weather, abilities and held items in battle**: those of the sample's wild and trainers' Pokémon first, then the rest by batches | Intimidate, Leftovers, rain… |
| 7 | **Trainers**: their data, sight and walking up, the trainer AI (its seven levels), switching, their words, money won, a battle that may be lost | the `play` judge fights a trainer it declares; the route's trainers come with their data at step 10 |
| 8 | **Doubles**: two against two, targets, an ally, two trainers, two wild Pokémon (it reads `others` from the encounter, feature 31; seen in the Pokédex when shown) | the arena's double battles, the two wild double groups |
| 9 | **Studio's battle look**: the sample's pictures and positions, its transitions, its experience screen | the battle looks as in Studio |
| 10 | **Studio's trainers and the battle words**: the trainers imported; the engine's battle words in GDScript for a developer's scripts (`start_trainer_battle` and its variants, `trainer_eye_sequence`, `call_battle_wild`, the result switches); the sample's battle scripts written by hand (feature 22b); common event 3's Nuzlocke branch | every battle of the sample starts as in Studio |
| 11 | **Mega Evolution and battle scripts**: the Mega Bracelet, Palbolsky's script (its hooks), the arena's level cap | the arena's last battles |

Later, each its own feature: the procedures used by a single move (200
moves), the rest of the abilities and items, move animations, triples and
hordes, roaming Pokémon, the Safari Zone.

## Step 1 — the logic, one against one

### Starting a battle

```gdscript
var setup := WgBattleSetup.new()
setup.kind = &"wild"                       # or &"trainer"
setup.sides = [player_pokemon, foe_pokemon] # Array[Array[WgPokemon]]
setup.can_flee = true
setup.can_lose = false
var battle := Wildgrass.battles.create(setup)   # or WgBattleSetup.wild(party, foe)
var events := battle.start()                 # the sending out
while not battle.is_over():
	match battle.needs()["kind"]:
		&"replace":
			events = battle.replace(1)           # the party's index sent out
		&"choice":
			events = battle.choose(WgBattleChoice.use(0))  # or switch_to(), run(), use_item() (step 4)
			events.append_array(battle.play_turn())        # every action, the end of turn
battle.result   # &"won", &"lost", &"fled", &"caught" (step 4), &"blown_away" (5f); later &"foe_fled"
```

- Every call returns its events. Each is a `WgBattleEvent`:
  - `kind`: `message`, `hp`, `faint`, `stat`, `status`, `send_out`,
    `recall`; step 3's `experience`, `level`, `learn`; step 4's `throw`,
    `caught` (later `sound`);
  - the battler concerned;
  - the message's key and values, or the HP before and after.
- `battle.needs()` says what the logic waits for: a choice for a battler,
  a replacement for a fainted one, nothing.

### A turn, as the reference's

1. **The player chooses.** Running is tried at once, as the reference's,
   before the foe chooses: success ends the battle (18:75); failure
   (18:76), and the turn goes to the foe.
2. **The AI chooses.** A wild Pokémon (the reference's level 0) picks a
   usable move at random, its target at random (one against one: the
   player's). With no usable move, it struggles.
3. **The order:**
   - switches, then items, then moves;
   - moves by priority, then by speed (stages and paralysis counted);
   - a speed tie is drawn, where the reference leaves it to its sort;
   - Trick Room turns the speed order around (with its move, step 5).
4. **Each action** in turn, unless its battler fainted meanwhile.
5. **The end of turn**, in the reference's order: effects on Pokémon,
   statuses (poison, toxic, burn), positions, sides, weather and the
   field, abilities, held items. Inside each, battlers by speed. Then
   every effect's counter goes down by one; those at zero end.
6. **Fainted Pokémon are replaced** at the end of the turn: the player
   chooses; the AI takes its next Pokémon. With none left on one side, the
   battle ends.

### A move

The reference's procedure:
1. **Can the user act?** Asleep, frozen, fully paralysed, confused, flinched.
2. **PP:** one used.
3. "{name} used {move}!"
4. **No target left:** "But nothing happened!" (18:106).
5. **Immunity:** "It doesn't affect {name}...".
6. **Accuracy:** "{name} avoided the attack!".
7. The procedure's chain: damage, the added effect's draw, statuses,
   stages, its own effect. Any link can stop the rest.

The numbers:
- **Damage:** the reference's formula, its rounding at each step:
  - `(level × 2 / 5 + 2) × power × A / D / 50`, then `+ 2`;
  - then the critical hit, the random factor 85–100 %, STAB (×1.5, ×2 with
    Adaptability), each of the target's types;
  - burn halves physical damage;
  - at least 1, at most the target's HP.
- **Critical hits:**
  - by stage: 0 never, 1 in 16, 1 in 8, 1 in 2, then always (stage 4 and
    more);
  - ×1.5;
  - a critical hit ignores the user's lowered attack and the target's
    raised defence.
  - `WgMove.critical_rate`'s comment says 1/4 and 1/3 for stages 3 and 4:
    it is corrected.
- **Stages:** −6 to +6;
  - `(2 + s) / 2` up, `2 / (2 − s)` down;
  - accuracy and evasion in thirds.
- **Accuracy:** the move's accuracy × the stage of (the user's accuracy −
  the target's evasion), bounded to ±6. A 0 accuracy never misses.

**The procedures in this step:**
- `basic` (229 of the sample's moves);
- `self_stat`, `self_status` (stages or a status on the user);
- `stat` and `status` (one procedure, as the reference's: statuses and
  stages on the target);
- Struggle.

They cover 324 of the sample's 728 moves fully. Of the others, 198 hit as
`basic` without their own effect, and 206 fail; step 5 fills most of them.

### Statuses and their effects

| Status | The reference's numbers (decision 1) |
|---|---|
| Sleep | 2 to 5 drawn, one less each try to act: asleep 1 to 4 turns; wakes and acts |
| Poison | 1/8 of max HP each end of turn |
| Toxic | n/16, n growing each turn; n back to 0 when switched out |
| Burn | 1/8 each turn; physical damage ×0.5 |
| Paralysis | speed ×0.25; 1 in 4 cannot act |
| Freeze | 1 in 5 thaws at each try; a thawing move thaws its user |
| Confusion | 2 to 5 turns; 1 in 2 hurts itself (40 power, typeless, physical) |
| Flinch | this turn only, if the target has not acted yet |

- **Type immunities:** Poison and Steel to poison, Electric to paralysis,
  Fire to burn, Ice to freeze.
- **Statuses are effects:**
  - `on_move_prevention_user` stops an action;
  - `on_end_turn_event` hurts;
  - `mod1_multiplier` halves a burnt Pokémon's damage;
  - `stat_modifier` slows a paralysed one (the reference's `spd_modifier`);
  - `on_status_prevention` keeps a second status out.

### Running away

As the reference's:
- `A` is the player's Pokémon's speed without stages; `B` the foe's,
  at least 4; `C` the tries so far.
- It succeeds if `A > B`, else if `rand(256) < A × 32 / (B / 4) + 30 × C`.
- `C` goes back to 0 when the player's Pokémon attacks.
- Refused in a trainer battle (18:79) or when `can_flee` is false (18:77):
  the player chooses again.
- A Ghost-type always gets away.

### The end

- The battle ends when one side has no Pokémon able to fight.
- `result`: `won`, `lost`, `fled`, `caught` (step 4), `blown_away` (a wild
  Pokémon roared away, 5f); later `foe_fled`.
- `lost` with `can_lose` false is what step 3 turns into the trip back to
  the centre.

## Step 2 — the engine's battle screen

A wild battle seen and played, in the engine's look: no picture of its own
(the engine ships none), the game's Pokémon pictures, its message box and
its sounds. Studio's look comes at step 9; until then the sample fights in
the engine's.

### Starting

- `Wildgrass.battles.start_wild(found)` opens it; awaited, it gives the
  result. The engine sets it as `Wildgrass.encounters.start`, so a step in
  the grass, a rod, Rock Smash and an event's Battle Processing (feature
  31) all start a battle instead of saying "appeared".
- The battle starts with the `audio` config's `battle_start` sound
  (Studio's `battleStart`), on the map before the transition, then the
  battle music. Every battle plays it, wild or a trainer's, however it
  starts; the reference forgets it for a wild battle a script starts.
  The sample's Studio names no file: it stays silent, as the reference.
- The battle music: the one an event set (`Wildgrass.audio.battle_music`,
  feature 22's Change Battle Music), else the `audio` config's
  `wild_battle` (Studio's `baseWildBattle`), played from its start. The
  map's music and ambience come back after.
- `can_lose` comes from the event (Battle Processing), else false. Its
  "can escape" the reference leaves out: its switch 41 keeps the player
  from running away, and the battle clears it. The engine keeps both: the
  event's `can_flee` (Studio's left true, as the reference) and the
  `battle` config's `no_escape_flag` (Studio's `switch_41`).
- A battle that may be lost ends as the reference's: no words, the party
  left as it is, the event goes on.
- No wild Pokémon comes out while the party has none able to fight, as
  the reference (`pokemon_alive == 0`); today's encounters do not check
  it. The Pokédex's "seen" stays where it is, before `start`.

### The transition (the engine's)

- The reference's RBY wild transition without its picture sheet: three
  white and three black flashes in 1.5 s (alpha `sin² × 180`, as the
  reference), then a fade to black in 0.5 s, then a cut to the battle.
- A game points `wildgrass/screens/battle_transition` to its own; step 9
  brings Studio's sheets.

### The screen (320×240)

The Pokémon stand where the reference puts them. The bars and the box
follow the main games' single screen (decision 5): the reference's own
places put the player's bar and its menu under the message box, so it
hides the bar while the player chooses. Step 9 brings the reference's
places with Studio's pictures.

| Part | Where | What |
|---|---|---|
| Background | (0, 0) | the map's `battle_background` texture if it has one, else a plain sky and ground drawn by the engine |
| Foe | anchor (242, 138), bottom-centre | its `front` picture, `front_offset_y` lifted |
| Player's Pokémon | anchor (78, 184) | its `back` picture |
| Foe's bar | (8, 16), 134×32 | name, gender, level, status, HP gauge (92 px) |
| Player's bar | (178, 140), 134×40 | the same, HP as `hp / max` |
| The battle's box | (0, 188), 320×52 | two lines of the logic's messages |
| Menu | in the box's right half, 2×2 | FIGHT, BAG, POKÉMON, RUN (Studio's `32:0`–`32:3`); "What will {pokemon} do?" in its left half |
| Moves | the box, 2×2 | each its name; its type and PP `pp / max` on the right |

- **The battle's box** is the screen's own, not the dialogue's: it shares
  its space with the menu. Its words are the texts' (`texts.label`, the
  values too: a move's name may be a key), written at the player's message
  speed, holding at its `[pause=seconds]` as a message box does (Studio's
  `[WAIT n]`; the other tags of the engine and the game are taken out,
  never shown); a message closes on Confirm or after the `battle` config's
  `message_seconds` (2 s, the reference's 120 frames).

- **The HP gauge**, as the reference's: green at 50 % and more, yellow
  from 1/6, red under 1/6; its width `ceil(92 × ratio)`, at least 1 px
  while alive.
- **Status tint** on the picture, the reference's 4-second loops: poison,
  freeze, paralysis, burn.
- The engine draws the bars and buttons with Godot's controls, as its
  other screens; a game replaces the scene (`wildgrass/screens/battle`).

### What plays

The screen plays the logic's events one after the other:

| Event | On the screen, as the reference |
|---|---|
| message | the message box; it waits for Confirm, or 2 s |
| `send_out` | the ball: the player's thrown from the left in 0.5 s, the foe's opened in place; the Pokémon grows from 0 in 0.1 s; its cry |
| `hp` | the gauge goes down 1 HP a frame, 12 to 60 frames; the hit sound by effectiveness (`move_effective`, `move_very_effective`, `move_not_very_effective`); the target blinks 3 × 0.2 s |
| `faint` | the `faint` sound (the reference plays `Down`, not a sound of its design), its cry lower, it sinks 32 px and fades in 0.1 s; its bar goes |
| `stat` | `stat_rise` or `stat_fall` sound (no picture sheet: the engine has none) |
| `status` | the bar's status; the tint |
| `recall` | `recall` sound, it shrinks to 0 in 0.1 s |

- **The intro:** the foe slides in from the left in 0.8 s, black, then
  shows; its cry; "A wild {name} appeared!"; the player's Pokémon is sent
  out, "Go! {pokemon}!".
- **The choice:** "What will {pokemon} do?" (`18:71`, commented out in
  the reference) in the box, the menu beside it (decision 5).
  - FIGHT: the moves; Cancel goes back; one without PP says so (logic)
    and the moves stay shown. The menu's cursor stays where it was.
  - BAG: step 4. Until then, the buzzer.
  - POKÉMON: the party screen in a new `battle` mode: Switch or Summary,
    no Cancel among them (the cancel key, as the reference); refused for one fainted (`20:33`), already out (`20:32`), an egg
    (`20:34`).
  - RUN: the logic's flee.
- **A fainted Pokémon of the player's:** the party screen opens in the
  `battle` mode; Cancel is refused (the reference asks nothing), its key
  not shown (the reference shows it).
- **Holding the fast key** (the reference's HOME) plays the screen four
  times faster: the `battle` config's `fast_action` (an input action) and
  `fast_factor`.
- **The end:** won: the `wild_victory` music (Studio's `baseWildDefeat`),
  the last message, then back to the map in a 16-frame fade. Fled: back
  at once. Lost: decision 4.

### Words

- `wg.battle.menu.fight`, `.bag`, `.pokemon`, `.run` (`32:0`–`32:3`);
  `wg.battle.what_will` (`18:71`); `wg.battle.pp` ("PP {pp}/{max}").
- The player's Pokémon sent out during a battle (the reference's
  `18:22 + HP % 2`: `18:24` and `18:25` never shown): by the foe's HP.
  Proposed (not checked against the main games): 70 % and more "Go!
  {pokemon}!" (`18:12`); 40 % "You're in charge" (`18:22`); 25 % "Go for
  it" (`18:23`); 10 % "Just a little more" (`18:24`); under 10 % "Your
  opponent's weak!" (`18:25`).
- Called back (the reference's `18:26 + HP % 5`): by the share of the
  foe's HP it took since it came out. Proposed: none "switch out!"
  (`18:26`), under 25 % "come back!" (`18:27`), 50 % "that's enough!"
  (`18:28`), 70 % "OK!" (`18:29`), more "Good job!" (`18:30`).
- So step 2 changes the logic too: `WgBattle` keeps, for each of the
  player's Pokémon, the foe's HP share as it came out, and picks these
  keys (`wg.battle.go.*`, `wg.battle.come_back.*`).
- A move's `hp` event says its hit (`effective`, `very_effective`,
  `not_very_effective`): the screen plays its sound without reading the
  messages after it.
- The sounds are the `audio` config's roles: `battle_start`, `wild_battle`,
  `wild_victory`, `trainer_battle` and `trainer_victory` (step 7c), `send_out`, `ball_open`, `recall`, `faint`, `stat_rise`, `stat_fall`,
  `move_effective`, `move_very_effective`, `move_not_very_effective`,
  `escape`. Studio's sound design names most (`sendingBall`,
  `openingBall`, `backBall`, `statRiseUp`…); the Studio layer maps them,
  and `faint` to the project's `Down` effect, as the reference plays it.

### Loading, as the reference's

- The reference makes the battle's sprites as the scene starts; each
  picture is read once and kept in its cache.
- Here: the screen's `_prepare` reads nothing. Opening it reads the
  background, the foe's front picture, the party's back pictures (six at
  most) and the two cries; the music streams. A Pokémon's moves and types
  are the data already read (`Wildgrass.data`).
- The screen is built while the transition's black hides it.
- Measured on the sample, a new process, the first battle: no frame of
  the transition or the intro over 1/60 s (the `smooth` judge).

### What changes elsewhere

- The sample's `play` judge: its four wild scenarios (the grass by day and
  night, the rods, a tool's battle) wait for "appeared"; they play a
  battle instead.
- The wiki page Start a wild battle (it said "the engine says it
  appeared until battles come").

### Tests

- The screen headless, its input simulated: a whole battle won, fled, a
  switch, a fainted Pokémon replaced; each event's timing (the HP gauge's
  frames, the blink); the gauge's colours and width.
- The party screen's `battle` mode: its refusals, Cancel refused.
- The `play` judge: the route's grass, a battle won and one fled; the
  `smooth` judge on the first battle.

## Step 3 — experience and the end

What a battle leaves behind:
- the experience and EVs the party earned, with the levels, moves and
  friendship they bring;
- the evolutions after the battle;
- on a defeat, the money lost and the trip back to the return point, with
  its common event.

The screen stays the engine's (decision 5). Studio's experience screen
comes at step 9.

### Who does what

- **The logic** (`WgBattle`, no node) works out and writes everything that
  needs no answer from the player:
  - experience, EVs, levels and their stats, friendship;
  - one event for each.
- **The screen** plays those events. It hands to feature 29 what needs the
  player:
  - a move learnt with four already known (`party.teach`, its screens over
    the battle);
  - an evolution, at the end (`party.evolve`).
- So a test still plays a whole battle with no screen. With no screen, a
  fifth move is not learnt and nothing evolves (the logic only lists them).

### Experience, as the reference's (`ExpHandler`)

- **When**: right after the action that knocks a foe out, then at the end
  of the turn for any foe knocked out that has not given yet. Nothing if
  the `battle` config's `no_experience_flag` is set (Studio's
  `switch_42`, BT_NoExp).
- **How much**, for a foe of level `Ne` and a receiver of level `Nr`:
  - `B = base_experience × Ne`, × 1.5 in a trainer's battle (step 7);
  - `L = 1`, or `((2Ne + 10) / (Ne + Nr + 10))^2.5` if
    `scaled_experience_flag` (Studio's `switch_50`);
  - `M` is the product of:
    - × 1.5 holding an item of `lucky_items` (the Lucky Egg);
    - × 1.5 if not caught by the player;
    - × 1.2 with friendship > 200;
    - × 1.2 past the level it would evolve at;
  - `exp = floor(B × L × M)`;
  - `D = 7`, or 5 scaled.
- **Who gets it** (decision 1: the reference's rule by default, in the
  config):
  - **With the Exp. Share** (`exp_share_item`, Studio's key item
    `exp_share`, in the bag): every able member not at the level limit
    gets `exp / D`, or `exp / 2D` if it did not fight this turn.
  - **Without it**: the whole able party, as the reference's
    (`hard_experience_flag` unset).
    - Those that fought this turn share `exp / (D × n)`, where `n` is how
      many fought.
    - The others get `exp / 2D`.
    - A Pokémon holding the item `exp_share` changes the shares as the
      reference's.
  - **`hard_experience_flag`** (Studio's `switch_40`): only those that met
    the foe, or hold `exp_share`.
  - "Fought this turn" is the reference's: on the field at the turn's
    start or sent in during it.
- **Kept past a level.** The experience counts up through each threshold:
  - a new `WgPokemon.gain_experience(amount)` keeps what goes past a
    level;
  - it stops at the level limit;
  - it returns each level gained with its stats before and after.
  - Today's `set_level()` sets the experience to the level's own; it does
    not change.
- **A level gained in battle**:
  - The battler first gives its HP to the Pokémon.
  - Then the Pokémon grows: level, stats, and the HP it gains.
  - Then the battler takes back its level, stats, maximum and current HP.
    Stages and effects stay.
  - Friendship: +5 under 100, +4 under 200, +3 above; × 2 caught in a
    Luxury Ball, × 1.5 holding a Soothe Bell (the reference's,
    `friendship_items`). Feature 29 counts none on a level, so it is not
    counted twice.
  - The level's moves:
    - with a free slot, the logic learns them;
    - with four known, it lists them for the screen (`party.teach`).
    - The new slot's PP are written back with the others.
- **EVs**: the foe's `effort`, given at once as the reference's, to the
  same receivers. Each is capped at the `party` config's `max_ev` (252),
  and the total at `max_ev_total` (510), as the reference's (it reads the
  total again before each stat).
- **Friendship lost on fainting**: −1. Knocked out by a foe at least 30
  levels higher: −5 under 200 friendship, −10 above.

### What the screen shows (the engine's)

- **"{pokemon} gained {exp} Exp. Points!"** for each Pokémon that gained
  some, in party order (Studio's `18:43`).
  - Boosted (Lucky Egg, traded): "gained a boosted…" (`18:44`).
  - With the Exp. Share, the main games' single line for those that did
    not fight: "The rest of your team gained Exp. Points thanks to the
    Exp. Share!" (`18:45`).
- **The player's bar gains an EXP gauge**, under the HP, as the main
  games:
  - It fills at the reference's pace: `2 × share` seconds, never slower
    than 1 point a frame, with the `experience_gain` sound.
  - At a level up:
    - the gauge is full, then empties;
    - the `level_up` sound;
    - "{pokemon} grew to Lv. {level}!" (feature 29's `wg.party.grew`);
    - feature 29's `level_up` screen over the battle, its stats until
      confirmed;
    - its moves (feature 29's words and screens);
    - then the gauge goes on.
  - A Pokémon not on the field shows the same lines and screens, without
    the gauge.
- Feature 29's screens open over the battle screen, which takes every key
  while it is on top. A test checks that they get the keys.

### The end

- **Won or fled**:
  - Each able Pokémon that gained a level in this battle evolves if it
    can (feature 29's `evolution_of(level)` and `evolve()`, its screen,
    over the black after the battle). This is the reference's rule: after
    a battle fled too, never after one lost.
  - `party.grow()` is not used in battle: its levels have already been
    played.
- **Pokédex**:
  - every foe sent out is seen;
  - every foe knocked out counts as "defeated", a new saved count per
    species (`Wildgrass.pokedex.defeated(id)`; an old save counts 0).
  - The reference shows it nowhere. The engine shows it nowhere either;
    a condition or a game may read it.
- **Lost, `can_lose` false** (the reference's order):
  1. "{player} has no more Pokémon that can fight!" (`18:56`).
  2. "{player} panicked and dropped ${money}…" (`18:57`; a trainer's,
     `18:58`, at step 7).
  3. "{player} blacked out!" (`18:59`).
  - **Money lost**: `payout[badges] × level`, clamped to the money held.
    - `payout` is the `battle` config's, the reference's
      `[8, 16, 24, 36, 48, 64, 80, 100, 120]`, its last one beyond.
    - `level` is the highest level in the party, as the main games; the
      reference takes that of the Pokémon last on the field (see below).
    - `badges` is the `battle` config's `badges_variable`, empty by
      default (0 badges) until the engine has badges (decision 8).
  - **The return point**:
    - Set by the `battle` config's `return_map_variable`,
      `return_x_variable` and `return_y_variable` (Studio's variables 47,
      48 and 49; the map by its number, `maps.map_of_number`, as feature
      21's transfer by variables).
    - The player arrives there facing up.
    - The wild encounters' countdowns are drawn again.
    - Then the config's `defeat_common_event` starts (Studio's 3). It
      heals the party: the engine does not, as the reference's.
  - **Without a return point** (no variables in the config, or map 0):
    step 2's end stays. The party is healed where the player stands: a
    game with no centres is never stuck.
  - **The event list that started the battle stops** (an event's Battle
    Processing, a script), the main one or a parallel one (a parallel
    common event starts again from its top while its switch is on). The
    reference lets it go on, its event forgotten, on the map the player
    was sent to.

### Words

- `wg.battle.gained`, `wg.battle.gained.boosted`,
  `wg.battle.gained.shared`, `wg.battle.lost.dropped`.
- Studio's lines above. Their number (`NUM7`, `NUM5`) is the second value;
  its code differs by language (`NUM7(0001,002C)` in English,
  `NUM7(0001,E07F)` in French).
  - The Studio layer's labels today match a code exactly. They will match
    its name and first value, so every language reads its number.
  - English's plural branch (`NUMBRNCH`, "Point[s]") becomes the engine's
    choice on a value in labels too (`{plural?s|}`), as it already does in
    messages: the battle gives `plural`, true for any number but 1.

### Sounds

- `experience_gain` (Studio's `experienceGain`).
- `level_up` (feature 29's).

### What the sample needs (decision 6: in this step)

- Losing in the sample sends the player to the centre (variables 47 to 49
  are set by a new game: map 3, cell 18, 42).
- Run headless today, its common event 3 does nothing:
  - its first condition, `!event_calling(4, 1)` ("is event 1 the nurse?"),
    is a script the Studio layer does not read;
  - its nurse's branch is a block of 355 scripts the engine does not run
    (`$pokemon_party.heal_party` with `<module>::FollowMe.update`, the
    player's "giving" and "taking" states).
  - So the party is not healed.
- The same blocks are in the nurse's common event 4: the sample's centre
  does not heal yet either.
- Read once coded: in Studio's sample the nurse is event 5 of map 3, not
  event 1. So `event_calling(4, 1)` is false there, and common event 3 heals
  at once and says nothing, as the reference does with that project. The
  nurse's animation plays when the player talks to her (common event 4).
- What the Studio layer learns for it:
  - `event_calling(common, event)`, a script word: the event's first
    command past its comments and its switches and variables set calls
    that common event (the reference skips the same three).
  - `enter_in_giving_pokemon_state` and `enter_in_taking_pokemon_state`:
    the look's `pokecenter` sheet (copied with the look's `walk` and `run`),
    a drawing each 12 ticks as the reference's, the player's own sheet and
    the way it faced back after. The walker learns poses for it:
    `animate_sheet`'s `sheet` option.
  - An imported game runs without the Studio layer: the map importer writes
    the same switches, variables and common event into the game's
    `battle.json` (`write_battle()`, its other fields kept), as it writes
    `movement.json`. Without it the sample's no-escape switch (step 2) and
    return point were never read.
- Ludovic, 05/12: the engine reads a Studio project's data, but never
  translates its Ruby scripts: the developer writes them in GDScript. The
  sample's nurse scripts (common events 3 and 4) are written by hand in
  its `studio/scripts/`, with the words above; the translator learns
  nothing for them.

### Tests

- **Experience**:
  - the formula against hand-computed values, each factor alone;
  - the three ways of sharing, the Exp. Share item and the key item;
  - several levels from one foe, the remainder kept, the level limit;
  - the battler's stats and HP after a level;
  - EVs capped at 252 and 510;
  - friendship up and down.
- **The screen**:
  - the gauge's pace;
  - feature 29's screens getting the keys over the battle;
  - a move learnt with four known;
  - an evolution after a battle won and after one fled, none after one
    lost.
- **The defeat**:
  - the three lines and the money (the highest level, clamped);
  - the trip to the return point and its common event;
  - healing in place without a return point;
  - the event list that started the battle stopped, a parallel one too;
    one whose battle may be lost goes on.
- **The sample**:
  - the `play` judge gains a battle lost: the lines, the money, the
    centre;
  - its battles' helper plays the level-up and move screens;
  - the `smooth` judge measures the first level gained.
- **Mutations** on each factor, each share, the caps, the return.

## Step 4 — the bag in battle and catching

What the player does with the bag in a battle:
- heal a Pokémon, cure it, give it back PP, raise a stat (X items);
- throw a ball and catch the wild Pokémon, name it;
- run away with a Poké Doll;
- a full party sends the caught Pokémon to a box.

The screen stays the engine's (decision 5). Studio's ball sheets and
its bag look in battle come at step 9. The PC's screen is its own
feature: here a box only receives.

### Who does what

- **The logic** (`WgBattle`) checks the item, uses it on the battler,
  draws the catch, and writes events, as for a move. So a test plays a
  catch with no screen.
- **The bag screen** gets a `battle` mode: it chooses an item and gives
  its id back.
- **The party screen** gets a `battle_item` mode: it chooses the Pokémon
  (and a move, for a PP item) and gives them back. It changes nothing on
  the Pokémon.
  - Today's `use` mode applies the effect at once on the `WgPokemon`. In
    battle that is wrong: the battler's `write_back()` at the end would
    overwrite it. In battle every effect goes through the battler.
- **The battle screen** plays the events, then welcomes a caught Pokémon:
  the Pokédex, the nickname, the box.
- **The boxes** are a new service, `Wildgrass.boxes`.

### Choosing an item

```gdscript
var choice := WgBattleChoice.use_item(&"potion", 0)      # the party's index
var choice := WgBattleChoice.use_item(&"ether", 0, 2)    # and the move's
var choice := WgBattleChoice.use_item(&"poke_ball")      # the foe
# battle_bag.gd, preloaded by the engine's battle screens:
var target := _BattleBag.item_target(battle, &"x_attack")     # none, active, party
var refusal := _BattleBag.item_refusal(battle, &"poke_ball")  # a key, or &""
var refusal := _BattleBag.item_refusal(battle, &"potion", 0)  # on that Pokémon
```

1. BAG opens the bag in its `battle` mode:
   - the `bag` config's new `battle_pockets`, in order (empty: every
     pocket; Studio: items, balls, medicine, berries, the reference's
     `[1, 2, 6, 4]`);
   - only the items marked `battle_usable` (a new `WgItem` field, false by
     default);
   - Confirm chooses ("Use", `wg.bag.use`); Cancel goes back to the menu.
2. The logic is asked first (`item_refusal`). A refusal is said in the
   bag, which stays open:
   - an item with no battle use: "{player}! This isn't the time for that!"
     (`wg.bag.not_now`, as the reference's);
   - a ball against two foes (step 8), at a foe out of sight (Fly, Dig:
     step 5): Studio's `20:50` and `20:52`, with those steps.
   - A ball in a trainer battle is no refusal: it is thrown, then blocked
     (below), as the reference's.
3. An item used on the Pokémon on the field (an X item, Dire Hit, Guard
   Spec: their battle use says `active`) asks nothing. An item used on a
   Pokémon opens the party screen in its `battle_item` mode:
   - each Pokémon shows "Able" or "Not able", from the logic
     (`battle_bag.gd`'s `item_refusal(battle, id, index)`), as feature 25's notes;
   - a PP item then asks its move, on the summary (feature 26), the
     battler's moves and PP;
   - Cancel goes back to the bag; choosing a Pokémon that cannot take it
     says "It won't have any effect." (`wg.bag.no_effect`) and stays.
4. `battle.choose(WgBattleChoice.use_item(…))`:
   - **a ball or a fleeing item** acts at once, as running away, before the
     foe chooses (the reference's `special_item_choice_action`);
   - **any other item** waits for its turn, in the items' place: after
     switches, before moves, by speed (step 1's order, the reference's).
   - The item leaves the bag when chosen, if it is used up (`consumed`).
     A choice is final in a one-against-one battle, so the reference's
     "given back on cancel" never comes up; step 8 brings it back, with
     the second battler's choice.

### Using an item (the reference's battle effects)

Each item kind has a battle use, registered on the battles service as the
items service registers its Pokémon uses (feature 23):

```gdscript
Wildgrass.battles.add_item_use(&"heal", {
	"refusal": func(battle: WgBattle, battler: WgBattler, item: WgItem) -> StringName: …,
	"use": func(battle: WgBattle, battler: WgBattler, item: WgItem, move: int) -> void: …,
})
```

A game adds its own kinds the same way. Every use starts with "{player}
used {item}." (`wg.battle.item.used`, Studio's `18:34`), then:

| Kind | What it does, as the reference's | Refused when |
|---|---|---|
| `heal` (HP) | `hp` or `hp_rate` of the max, an `hp` event, "{pokemon}'s HP was restored." (`19:387`) | full HP, or fainted |
| `heal` (statuses) | cures its `statuses` (step 1's `cure()`): "was cured of its poisoning" (`19:246`), burn (`19:264`), paralysis (`19:279`), thawed (`19:294`), woke up (`19:312`); confusion too, "snapped out" (`19:351`) | none of them |
| `heal` (revive) | `fainted` in its statuses: only on a fainted Pokémon, back to `hp`/`hp_rate`; it stays on the bench (one against one, the fainted one is never out) | not fainted |
| `pp`, `all_pp` | the battler's PP, one move or all | full PP |
| `stat_boost` | `battle_statuses.gd`'s `change_stage` (step 1), its words; friendship as the item says | the battler cannot fight, or its stage is +6 |
| `focus` (Dire Hit) | +2 critical stage while out (the reference's Focus Energy effect; it shares it with the move) (an effect on the battler, `critical_count_modifier`); "{pokemon} used the {item} to get pumped!" (`19:1007`) | it has it already |
| `mist` (Guard Spec) | Mist on the player's side for 5 turns: the foe's moves lower no stat (a side effect, a new hook `on_stat_decrease_prevention`); "Your team became shrouded in mist!" (`18:142`); at its end, the reference's `18:144` | the battler cannot fight, or Mist already there |
| `ball` | the catch (below) | see above |
| `fleeing` | "You used {item}." (`53:110`), "You got away safely!" (`18:75`): the result is `fled` | a trainer battle, `can_flee` false, the no-escape flag: "This isn't the time for that!", as the reference's |

- An item that does several things (Full Restore) is refused only when
  it does none.
- Each refusal is checked when choosing, and again at the item's turn.
  Then "But it had no effect!" (`18:70`), and the item goes back to the
  bag, as the reference's Dire Hit and Guard Spec.
- Whether `heal` does something, the HP it gives, the PP of `pp` and
  `all_pp` and the friendship of every kind are the bag's rule
  (`party/item_rules.gd`, feature 8), read on the battler: one rule, in a
  battle and out of it. A revive giving no HP is refused in both. Only
  confusion is the battle's own.
- `heal`, `pp` and `stat_boost` act on the battler; `write_back()` takes
  them to the Pokémon at the end, as for damage.
- Healing a wild Pokémon or a trainer's (step 7's AI) uses the same uses:
  the `.wild` and `.foe` lines are there (`19:388`, `19:389`).

### The catch, as the reference's (`CatchHandler`)

- **Blocked**:
  - in a trainer battle (unless the ball's data says `thief`, the
    reference's Rocket Ball);
  - when the species' `catch_rate` is 0;
  - when the `battle` config's `no_catch_flag` is set (Studio's
    `switch_43`, BT_NoCatch).
  - The ball is thrown and knocked away: "The Trainer blocked your Poké
    Ball! Don't be a thief!" (`18:69`). The reference gives the ball back
    to the bag (decision 9, row "blocked ball").
- **The rate**, for a foe of max HP `M` and HP `H`:
  - `a = floor((3M − 2H) × catch_rate × ball × status / 3M)`;
  - `catch_rate` is the species form's, times the ball's rule (below);
  - `ball` is the ball's data `catch_rate`: 1, 1.5 (Great Ball), 2 (Ultra
    Ball), 255 (Master Ball);
  - a ball whose data says `always` (Studio's Master Ball) catches at
    once, without the formula (the reference can fail: see "Where the
    reference is wrong");
  - `status`: the `battle` config's `catch_status_rates`, the reference's
    2.5 asleep or frozen, 1.5 poisoned, paralysed, burnt.
- **The balls' rules**, the ball's data `catch_rule`, as the reference's:

  | Rule | × |
  |---|---|
  | `dive` | 3.5 fishing or surfing |
  | `dusk` | 3.5 in a cave or at night |
  | `fast` | 4 if the foe's base speed is 100 or more |
  | `heavy` | added, not multiplied: −20 up to 204.7 kg, then +20, +30, +40 by weight; the rate kept in 1–255 |
  | `level` | 8, 4 or 2 when the player's battler's level is at least 4×, at least 2×, above the foe's |
  | `love` | 8 if the same species and opposite genders |
  | `lure` | 3 fishing |
  | `moon` | 4 if the Pokémon's own form evolves with a Moon Stone (the reference reads the species' first form) |
  | `nest` | under level 30: `(41 − level) / 10` in 4096ths, kept in 1–4 |
  | `net` | 3 against Water and Bug (Studio's types 3 and 12) |
  | `quick` | 5 on the first turn |
  | `repeat` | 3 if the species was caught before |
  | `timer` | `1 + turn × 1229 / 4096`, at most 4 |
  | `dream` | 4 asleep |
  | `beast` | 5 against an Ultra Beast, 0.1 against others |

  - Any other ball is ×0.1 against an Ultra Beast (the `battle` config's
    `ultra_beasts`, the reference's eleven).
  - A game adds a rule: `Wildgrass.battles.add_catch_rule(name,
    func(battle, ball) -> float)`.
  - What the rules need comes with the battle's setup, filled by
    `start_wild`: `fishing` (the encounter's tool, a new field of
    `found`), `surfing`, `in_cave` (the `battle` config's
    `cave_condition`, a story condition; Studio: `on:system_tag=cave`,
    the reference's `TCave` under the player), `surfing` (its
    `surfing_condition`; Studio: `on:system_tag=pond|on:system_tag=sea`)
    and `night` (its `night_condition`, by default `time:night`, the day
    and night's night, feature 16; Studio: `switch_12`, TJN_NightTime, as
    the reference's).
  - `on:<data>=<value>` is a new word of the story conditions: the cell
    the player stands on has that tile data, as feature 2's
    `faces:<data>=<value>` for the cell it faces.
- **Critical capture**, as the main games (the reference catches at once:
  see "Where the reference is wrong"):
  - its chance by species caught (`Wildgrass.pokedex.caught_count()`):
    more than 600 ×2.5, 451 ×2, 301 ×1.5, 151 ×1, 31 ×0.5, else none;
  - drawn if `rand(256) < a × m / 6`;
  - then one shake test: caught after 1 shake, else broken free.
- **The shakes**: `a ≥ 255` catches at once (3 shakes shown). Else 4
  tests, each `rand(65536) < floor(65536 / (255 / a)^0.1875)`; the first failure
  stops. Caught after 4 successes; the ball shakes 3 times at most.
- **The draws** use the logic's "other" generator, so a test seeds a
  catch.
- **Failed**: the message by shakes (`18:63`–`18:66`: 0 "Oh no! The
  Pokémon broke free!", 1, 2, 3), and the turn goes on: the foe acts, as
  after a failed run.
- **Caught**:
  1. "Gotcha! {pokemon} was caught!" (`18:67`), a `caught` event;
  2. the experience for the foe (step 3's, the reference gives it);
  3. the result is `caught`, the battle is over.

### Welcoming a caught Pokémon

The screen, after the logic's last event (the order is decision 9's; the
reference's is Gotcha, Pokédex, nickname, box, then experience):
1. The `caught` jingle over the `wild_victory` music, then the music
   alone (the reference's ME `catchCreature`).
2. **Pokédex**: a species never caught before is marked seen and caught. If the
   Pokédex is open (its config's `condition`, feature 13): "{pokemon}'s
   data was added to the Pokédex." (`18:68`) and its entry screen
   (feature 13) over the battle.
3. **The nickname**, if the `battle` config's `nickname_question` is
   true: "Give a nickname to the {pokemon} you caught?" (`30:0`), Yes /
   No (`wg.yes`, `wg.no`), then the naming screen (feature 24): 12
   letters, starting with the Pokémon's name, "What is {pokemon}'s
   nickname?" (`43:5`), the Pokémon's icon in place of the character (a
   new `icon` argument). The name left as it was gives no nickname.
4. **What the ball does**: the ball's data `caught_friendship` (the
   Friend Ball's 200), `caught_heal` (the Heal Ball).
5. **The Pokémon**: the battler's `write_back()` to the foe's
   `WgPokemon` (HP, status, PP), done by the logic as it catches; then
   its `ball`, `caught_at` (now), `caught_level`
   (`Wildgrass.battles.keep_caught(battle)`).
6. **Where it goes**: `Wildgrass.party.receive(pokemon)`:
   - the party if it has room, else a box;
   - the `party` config's new `stored_flag` set true if boxed, false if
     not (Studio's `switch_9`, SYS_Stored);
   - boxed: "{pokemon} has been transferred to {box}!" (`30:1`).
7. **Quests**: `catch_pokemon` and `beat_pokemon` recorded (feature 7).
8. The fade back to the map, as after a battle won. Pokémon that grew
   evolve after (step 3).

### The boxes

- **`Wildgrass.boxes`** (`WgBoxesService`) and its `boxes` config:
  - `count` 15, `size` 30 (the reference's);
  - `names`: a label each; past them "Box {number}" (`wg.box.name`);
  - `grows`: a new box when all are full (the reference's), else a ball
    is refused with every box full ("There's no room left…",
    `wg.bag.no_room`, the main games');
  - `heal_stored` true: a stored Pokémon is fully healed, as the
    reference's;
  - `current_value`: a story value that gets the current box, empty by
    default (Studio's `variable_4`, Boxes_Current).
- **Storing**, as the reference's: the current box, else the first box
  with room (which becomes the current box), else a new box.
- **The service**: `store(pokemon)` (its box, or -1), `at(box, slot)`,
  `take(box, slot)`, `name(box)`, `count()`, `current`, `state()` and
  `restore()`. The PC's feature adds the rest (moving, renaming,
  wallpapers).
- **Saved** with the game. A stored Pokémon is kept as its saved data and
  made at the first `at()`: a save with 450 stored loads as fast as one
  with none.
- `Wildgrass.party.add()` stays as it is (false when full). `receive()`
  is the new way in: an event's `give_pokemon` (feature 22) and the Studio
  layer's `add_pokemon` use it, and no longer fail on a full party.

### What the screen shows (the engine's)

The catch's events:

| Event | On the screen |
|---|---|
| `throw` | the existing ball (step 2's) thrown from the left at the foe in 0.4 s, an arc of 64 px, `send_out`; it opens (`ball_open`), the foe shrinks into it in 0.2 s; it falls and bounces for 1 s (`ball_bounce` at 0.2, 0.6, 1 s); 0.5 s; each shake 0.5 s and 0.5 s still (`ball_shake`) |
| caught | `ball_caught`, 0.5 s of sparkle (a few drawn dots, no picture) |
| broken free | `ball_break`, the foe grows back in 0.2 s |
| blocked | `ball_deflect`, the ball knocked away in 0.3 s, an arc of 48 px |

- The `throw` event says the ball, the shakes, and caught or not; the
  messages come after it, as after a move's `hp`.
- The timings are the reference's. Its ball sheet (`graphics/ball/`, 32
  cells) is Studio's look: step 9 draws it.

### Words

- `wg.battle.item.used` (`18:34`); `wg.battle.item.no_effect` (`18:70`);
  `wg.battle.hp_restored` (`19:387`, three lines); `wg.battle.cured.poison`,
  `.burn`, `.paralysis` (`19:246`, `19:264`, `19:279`, three lines each;
  thawed, woke up and snapped out are step 1's); `wg.battle.pumped`
  (`19:1007`); `wg.battle.mist`, `wg.battle.mist.foe` (`18:142`,
  `18:143`); `wg.battle.mist.ended`, `wg.battle.mist.ended.foe`
  (`18:144`, `18:145`).
- `wg.battle.ball.shake_0` to `shake_3` (`18:63`–`18:66`);
  `wg.battle.ball.blocked` (`18:69`); `wg.battle.caught` (`18:67`);
  `wg.battle.dex_added` (`18:68`).
- `wg.battle.item.fled` (`53:110`).
- `wg.battle.nickname` (`30:0`); `wg.naming.nickname` (`43:5`).
- `wg.box.sent` (`30:1`: `[VAR BOX(0001)]` as `{box}`); `wg.box.name`
  ("Box {number}", below); `wg.bag.no_room` (no Studio line).
- The boxes' names: Studio's fifteen lines `16:0`–`16:14`. For a sixteenth
  box the reference writes line `16:1` with its `2` replaced by the
  number; in Japanese it is a fullwidth "２", so the reference writes
  "ボックス２" again. The Studio layer makes `wg.box.name` from line
  `16:1`: its last digit, ASCII or fullwidth, becomes `{number}`.
- `53:110` and `18:34` hold codes the label converter drops today (the
  item with its article, a colour). The item's codes are read as
  `{item}`; the colour is dropped, as for `wg.bag.used`.

### Sounds

New roles of the `audio` config:
- `caught`: Studio's `catchCreature` (an ME, `audio/me/caughtjingle`);
- `ball_bounce`, `ball_shake`, `ball_caught`, `ball_break`, `ball_deflect`:
  the reference plays fixed files, not roles of its sound design. The
  Studio layer maps them to `audio/se/pokerebond`, `pokemove` and
  `pokeopenbreak` (`ball_caught` at pitch 180, as the reference's).
- The import copies them. The sample lacks `pokerebond` and
  `pokeopenbreak` today.
- `write_audio_config` does not rewrite an existing `audio.json`: it
  learns to add the missing roles, keeping the game's own (else the sample
  never gets them, the trap of step 3's `battle.json`).

### Loading, as the reference's

- The reference reads the ball's sheet at the first throw and keeps it in
  its cache; its sounds are read as they play.
- Here: the battle screen reads the catch's six sounds as the bag gives a
  ball back, before the throw starts. The naming and Pokédex screens load
  as their features do.
- The boxes read nothing at start: a stored Pokémon is made when asked.
- The `smooth` judge measures the first throw and the welcome.

### The Studio layer

- **Items**:
  - `battle_usable` from `isBattleUsable`;
  - `BallItem` keeps its kind `ball`; its data gets `catch_rate`
    (Studio's `catchRate`), `always` when it is 255 and the ball has no
    rule (the Master Ball), and from its id: `catch_rule` (`dive_ball` →
    `dive`…, `beast_ball` → `beast`), `caught_friendship` 200
    (`friend_ball`), `caught_heal` (`heal_ball`), `thief`
    (`rocket_ball`, if the project has one);
  - a ball whose rule already carries its bonus gets `catch_rate` 1:
    Studio's Dive Ball says 3.5 and its rule ×3.5 again (the reference's
    ×12.25 on water); its Dream Ball says 255 and its rule ×4 asleep
    (decision 9);
  - the battle heals keep confusion (today's `STATUSES` drops it); flinch
    stays dropped;
  - `StatBoostItem` → `stat_boost`: `stat` from `ATK_STAGE`… (`ACC_STAGE`
    → `accuracy`; today's `STATS` lacks them), `count`, friendship from
    `loyaltyMalus`;
  - `dire_hit` → `focus`, `guard_spec` → `mist` (Studio gives them the
    bare `HealingItem` kind);
  - `FleeingItem` → `fleeing`.
  - The sample's 935 items imported again.
- **Configs the importer writes** (an imported game runs without the
  Studio layer):
  - `battle.json`: `no_catch_flag` (`switch_43`), `cave_condition`,
    `surfing_condition`, `night_condition` (`switch_12`), its other fields
    kept (`ultra_beasts`: the config's default, the reference's eleven);
  - `bag.json`: `battle_pockets`;
  - `boxes.json`: the fifteen names, `current_value` (`variable_4`);
  - `party.json`: `stored_flag` (`switch_9`);
  - `audio.json`: the new roles.
  - A game with its own `bag.json`, `party.json`, `boxes.json` or
    `audio.json` gets only the fields (the roles) it lacks, its own kept;
    an audio role without a file Godot plays is left out unsaid there, as
    before; a role added keeps a sound file the game already has as it is (the
    files an earlier import left in MS ADPCM are still written again
    decoded).
  - The boxes' names are keyed (`box.1.name`…) and their words written
    with the translations: `write_boxes_config()` runs before them.
- **Scripts**: `add_pokemon` (feature 22) and the engine's `give_pokemon`
  use `party.receive()`; the stored switch is set by it, not by the
  script context. `add_rename_pokemon` opens the naming screen with the
  icon (today it logs it as missing): a coroutine, its translated script
  writes `await add_rename_pokemon(…)`.
- **Sounds**: `catchCreature` is the `caught` role; the ball's sounds are
  fixed files (`pokerebond` for a bounce and a ball knocked away,
  `pokemove`, `pokeopenbreak`), each said once if the project lacks it.
- **Studio's look** (feature 27): its bag and party screens learn the
  `battle` and `battle_item` modes (their key words: "Use", as the
  `menu` mode's).

### What changes elsewhere

- `WgBattleChoice.use_item()`; `WgBattleEvent`'s kinds `throw` and
  `caught`; the result `caught` (step 1's code above).
- Every reader of the result: `play()` evolves after `caught` as after
  `won`; the screen fades as after `won`; step 10 maps it to Studio's
  `switch_38` (BT_Catch). The reference takes no branch of the event after
  a catch: neither won, nor escaped, nor lost.
- `beat_pokemon` was not recorded by step 3: a foe knocked out records it
  too.
- The party screen's `battle_item` mode, the bag screen's `battle` mode.
- `WgServices` gets `boxes`; the save its `boxes` part.
- `05b-text-keys.md`: the keys above.
- The wiki page Start a wild battle: the bag and catching.

### The sample

- The player catches a wild Pokémon in the route's grass with the ten
  Poké Balls of map 3 (`give_item(&"poke_ball", 10)`).
- Its party has room: the box is reached only by the tests, and by the
  `play` judge with a party filled first.

### Tests

- **The logic**:
  - each kind's use and refusal on the battler, and nothing on the
    `WgPokemon` before the end;
  - the item taken from the bag when chosen, kept when refused or given
    back (Dire Hit twice);
  - an item's place in the turn (after a switch, before a priority move);
  - the catch rate against hand-computed values: HP, status, each ball's
    rule alone, the Ultra Beasts, the heavy ball's bounds, the Master
    Ball against a rare Ultra Beast;
  - the shakes seeded (0 to 3, caught), the critical capture's thresholds;
  - blocked: a trainer battle, a rate of 0, the flag; the ball given back;
  - the result `caught` and the experience after it; a failed throw
    gives the foe its turn;
  - a fleeing item, and its refusals.
- **The screens**:
  - the bag's `battle` mode: its pockets, only battle items, a refusal
    said in the bag, Cancel;
  - the party's `battle_item` mode: the notes, the move for a PP item,
    Cancel back to the bag;
  - the throw's timings and sounds, each ending (caught, broken, blocked);
  - the welcome: the Pokédex line only for a new species, the nickname
    asked and declined, the icon on the naming screen.
- **The boxes**: storing (the current box, the next, a new one; refused
  when `grows` is false), the names past the list, the heal, the stored
  flag, saved and restored, a stored Pokémon made only when asked.
- **The Studio layer**: the balls' data from their ids, the X items'
  stats, Dire Hit and Guard Spec, confusion kept; the configs written by
  the importer; `wg.box.name` from line `16:1` in English, French and
  Japanese.
- **The sample**:
  - the `play` judge catches a Pokémon in the route (seeded), declines the
    nickname, then fills the party and catches one to a box;
  - the `smooth` judge measures the first throw.
- **Mutations** on the rate formula, each rule, the shake test, the
  critical thresholds, the store order.

### Choices for Ludovic (decision 9)

| Setting | Default (the reference's) | Studio | Mirage (proposed) | Proposed |
|---|---|---|---|---|
| Order of the welcome | — | — | to confirm | the main games': Gotcha, experience, Pokédex, nickname, box. The reference gives the experience last, after naming. With the experience first, the logic writes all its events and the screen welcomes after: simpler. |
| `battle.nickname_question` | true | true (the reference's option, not in Studio's configs) | to confirm | as is |
| A blocked ball (trainer, no-catch flag) | given back | given back | to confirm | given back; a `battle.blocked_ball_lost` setting (the main games lose it) |
| The Dream Ball | Studio's data `catchRate` 255 and its rule ×4 asleep: nearly always caught | the same | to confirm | `catch_rate` 1 and ×4 asleep (the main games'), as the Dive Ball: the Studio layer gives 1 to every ball whose rule carries its bonus |
| Battle-usable items with no effect (the sample's 27: `x_attack_2`, `dire_hit_2`, `red_flute`…) | the reference uses them up for nothing | the same | to confirm | "This isn't the time for that!", kept |
| Dire Hit and Guard Spec | — | — | — | now (else step 5, and the bag refuses them until then), with the new `on_stat_decrease_prevention` hook; step 5's Mist move uses it |
| `boxes.count`, `boxes.size` | 15, 30 | 15, 30 | to confirm | as is |
| `boxes.grows` | true (a new box when all are full) | true | to confirm | as is |
| `boxes.heal_stored` | true | true | to confirm | as is |
| The last item used (the reference's X key in its choice: the last ball or item, used again) | — | the X key | — | step 9, with Studio's choice screen; the bag keeps nothing until then |
| The branch after a catch | none taken | none | — | step 10: `caught` its own result, the switch `38` |

## Step 5 — the common procedures

The sample's moves name 58 procedures used by 2 moves or more (528 of its
728 moves). Step 1 plays `basic`, `stat`, `status`, `self_stat` and
`self_status` (324 moves). `z_move` and `self_stat_z_move` (12 moves) do
nothing in the reference either: they stay out (see *Not here*). That
leaves 52 procedures and 192 moves, in six batches, one PR each, in this
order:

| # | Batch | Procedures (moves) | What the engine needs first |
|---|---|---|---|
| 5a | **Damage of their own** | `multi_hit` (14), `2hits` (6), `recoil` (12), `absorb` (9), `explosion` (2), `jump_kick` (2), `stomp` (4), `a_fang` (3), `full_crit` (2), `sacred_sword` (3), `psyshock` (2), `fixed_damage` (2), `hp_eq_level` (2), `super_fang` (2), `ohko` (4), `false_swipe` (2), `flail` (2), `eruption` (2), `wring_out` (2), `low_kick` (2), `heavy_slam` (2), `stored_power` (3): 84 moves | the procedure's hooks (below), the history, HP given back |
| 5b | **Turns** | `2turns` (12), `solar_beam` (2), `reload` (8), `outrage` (2), `future_sight` (2): 26 | a forced next action (no choice, no PP), a semi-invulnerable state, an effect on a position |
| 5c | **Hindrances** | `protect` (9), `bind` (8), `cantflee` (7), `smack_down` (2), `foresight` (2), `follow_me` (3), `mirror_move` (2): 33 | hooks against switching and running away, the order of the turn's actions |
| 5d | **Healing and the side** | `heal` (6), `heal_bell` (3), `haze` (2), `splash` (3), `add_type` (2), `reflect` (3), `brick_break` (2), `thing_sport` (2): 23 | effects on a side (walls), a third type |
| 5e | **Weather and terrain** | `weather` (4), `heal_weather` (3), `terrain` (4), `pledge` (3): 14 | the least of weather and terrain (below) |
| 5f | **Switches and items** | `u_turn` (2), `roar` (2), `dragon_tail` (2), `thief` (2), `pluck` (2), `trick` (2): 12 | a switch in the middle of a turn, the held item in battle apart from the Pokémon's |

**Weather and terrain** belong to step 6. Batch 5e does the least its
moves need: a weather or a terrain set for 5 turns, its words when it
starts, each turn and when it ends, and its effects in `each_effects`.
What weather does to damage, abilities and items (rain's ×1.5…) comes
with step 6.

Each batch keeps the reference's numbers in the `battle` config (its
`Moves` group), with the main games' in its comments.

### The procedure's hooks

A procedure (`WgMoveProcedure`) overrides what it changes, as the
reference's. Step 5 adds:
- `is_immune`, `chance_of_hit`: the checks of each target;
- `power_of`, `damage_of`, `effectiveness_of`, `is_critical`: the damage;
- `hit`: one blow on a target, with its words;
- `on_failure(reason)`: the move reached no target; the reason is
  `immunity`, `blocked` (Protect), `accuracy` or `no_target`.

`proceed` returns whether the move reached a target. The battler keeps
its `history` of moves used (`{move, turn, success}`; `last_used()`), as
the reference's. A move stopped before it starts (asleep, paralysed) is
kept, but not as a success.

The checks of each target, in order:
1. **immunity:** "It doesn't affect {pokemon}…";
2. **kept off** (`on_move_prevention_target`, a new hook of the effects:
   Protect, Dig's hole…): the effect says its own words;
3. **accuracy:** "{pokemon} avoided the attack!", or "But it failed to
   affect {pokemon}!" when it had no chance (a one-hit KO on a higher
   level).

The reference checks accuracy first, then immunity, then Protect: a
Protect user is "missed". The main games' order is ours.

**The words of a blow before the faint.** `hurt()` takes the words said
after the HP bar and before the faint ("A critical hit!", "It's super
effective!", "{pokemon} is damaged by the recoil!"). Before, a target
fainted before its critical hit was said.

`hurt()` may take 0 HP: False Swipe on 1 HP. Healing, draining and the
recoil are in `battle_health.gd` (the bag's healing items use it too).

### Batch 5a: damage of their own

- **Multi-hit:** the blows drawn among `multi_hit_counts` (the
  reference's `[2, 2, 2, 3, 3, 5, 4, 3]`); `2hits` always 2. Each blow
  draws its critical hit and its random factor. It stops when the user
  or the target faints. Then "Hit {count} time(s)!" (Studio's 18:33, its
  plural from the count). The added effect is drawn once, after the
  blows. The effectiveness is said at the last blow: the planned last,
  or the one that knocks the target out.
- **Recoil:** the damage dealt ÷ the move's factor (`recoil_factors`,
  else `recoil_factor` 4), at least 1, "{pokemon} is damaged by the
  recoil!" (19:378). Mind Blown is not in the reference's table: ¼ of
  the damage. Struggle takes ¼ of its user's max HP, as before.
- **Absorb:** the damage dealt ÷ the move's factor (`drain_factors`, else
  2; Draining Kiss and Oblivion Wing ¾), at least 1, "{pokemon} had its
  energy drained!" (19:905) about the target; nothing at full HP. No
  added effect is drawn, as the reference's.
- **Explosion:** the user faints after its blow. It also faints when it
  misses, the target is immune or kept off; not when no target is left.
- **Jump Kick:** missed, immune, kept off or no target: its user loses
  half its max HP, "{pokemon} kept going and crashed!" (19:908). Not when
  the user could not move.
- **Stomp, Heavy Slam:** against a target that used Minimize (the
  `minimize` effect; Minimize itself is a single move's procedure, for
  later), twice the power and no miss.
- **Fangs:** as the reference's, the effect chance drawn once, then a
  status or a flinch, even odds. `fang_apart` draws each on its own (the
  main games').
- **Full crit:** always a critical hit.
- **Sacred Sword:** the target's defense stages and evasion left out (its
  user's accuracy still counts).
- **Psyshock:** a special move that hits the Defense. The reference makes
  it physical for the whole engine (burn halves it, Reflect reduces it);
  here it stays special.
- **Fixed damage, level, Super Fang:** Sonic Boom 20, Dragon Rage 40
  (`fixed_damages`, else 1); the user's level; half the target's HP, at
  least 1. No critical hit, no effectiveness; a type that does nothing
  still does nothing.
- **One-hit KO:** the user's level less the target's, plus `ohko_chance`
  (30); no chance against a higher level. All the target's HP; "It's a
  one-hit KO!" (18:100) before the faint (the reference: after). Sheer
  Cold does nothing to an Ice type.
- **False Swipe:** the target keeps 1 HP.
- **Variable power:** Flail and Reversal by the user's HP (the reference's
  shares 0.7, 0.35, 0.2, 0.1, 0.04); Eruption and Water Spout `power ×
  HP / max HP`; Wring Out and Crush Grip `120 × the target's HP / max
  HP`; each at least 1. Low Kick and Grass Knot by the target's weight
  (the form's `weight`, in kg: 10, 25, 50, 100, 200); Heavy Slam and Heat
  Crash by the target's weight ÷ the user's (0.5, 0.3334, 0.25, 0.2);
  Stored Power and Power Trip +20 by stage raised; Punishment 60 + 20 by
  the target's stage raised, at most 7.
- **Brick Break** waits for the walls (batch 5d); it hits as `basic`.

Words: `wg.battle.hit_times`, `one_hit_ko`, `failed_to_affect`,
`drained`, `crashed`, from Studio's lines.

### Batch 5a's tests

Each procedure against hand-computed values and at each bound (the
shares and weights at their exact limits, a one-hit KO at an equal and a
higher level, False Swipe and Super Fang on 1 HP, the least power of 1);
the words' order (critical hit, effectiveness, recoil, crash and one-hit
KO before the faint); each failure's reason (immune, kept off by a test
effect, missed, no target, the user kept from moving); the history; the
config's wrong numbers reset. Mutations: each rule of each procedure,
each check's order and reason, the config's checks.

### Batch 5b: turns

**A forced action.** An effect may choose its battler's action
(`forced_choice`, a new hook): a two-turn move's second turn, a
recharge, a rampage. Then `has_chosen()` is true with no choice, so the
battle screen shows no menu, and the wild AI asks nothing. A forced move
spends no PP (`WgBattleChoice.forced`). A move stopped before it starts
(asleep, paralysed, flinched) now calls `on_failure` with the reason
`usable_by_user`. A charge or a rampage stopped that way ends, as in
the main games. The reference counts some of them on through sleep and
flinching, by a rule that names the opposite of what it does.

- **Two-turn moves** (`2turns`):
  - **First turn:** "{pokemon} used Fly!", then its own words
    (`wg.battle.charge.<move>`). Skull Bash raises its Defense
    (`charge_stages`). Fly, Bounce, Dig, Dive, Phantom Force and Shadow
    Force put their user out of reach (`out_of_reach_moves`): a move not
    in its list misses it ("avoided"). Earthquake reaches a Pokémon
    underground, Thunder one flying. The weather's and terrain's moves
    reach anyone.
  - **Second turn:** used again, as `basic` (accuracy, damage, its added
    effect). Stopped (asleep, missed, no target), the charge is lost.
  - Solar Blade has no words in the reference; here it says Solar Beam's
    line. Freeze Shock's line is Studio's 19:866, where its neighbours
    are; the reference reads a line of file 59 that is about PP.
- **Solar Beam:** a two-turn move until the weather (batch 5e):
  - at once in the sun;
  - half its power in rain, sand or hail.
- **Recharge** (`reload`): once the move has hit, the next turn is
  forced: "{pokemon} must recharge!" (19:851), with no "used". Missed or
  kept off: no recharge.
- **Rampage** (`outrage`): 2 or 3 turns in all (`rampage_turns`), then
  the user is confused (19:345), unless it already is. Stopped before
  its last turn: no confusion. Stopped at its last: confused.
- **Future Sight:** checked at once (immunity, accuracy), no damage.
  "{pokemon} foresaw an attack!" (19:1080). At the end of the turn after
  next (`future_turns` 3), whoever stands at that position takes it:
  "{pokemon} took the Future Sight attack!" (19:1086). Its accuracy,
  immunity and damage are counted then, from its user as it is then. A
  position already foreseen: "But it failed!". Doom Desire says the same
  line, as the reference's.

A ball thrown at a Pokémon out of reach is refused in the bag: "It's no
good! It's impossible to aim at a Pokémon that's not in sight!" (20:52,
step 4's note), `wg.bag.out_of_sight`.

Words: `wg.battle.charge.<move>` (14 moves), `must_recharge`, `foresaw`,
`took_attack`, `wg.bag.out_of_sight`.

### Batch 5c: hindrances

**What the engine gets first.**

- **Escaping refused.** A new effects' hook, `escape_refusal(battle,
  battler, running)`, lets an effect keep its battler from running away or
  switching. It gives its words and returns true. Like the engine's other
  refusals (a trainer's battle, `can_flee` off), the player then chooses
  again: "{pokemon} can't escape!" (19:878). A Ghost is never held, as
  in the main games.
- **An effect on a battler ends with its words.** At the end of turn, a
  battler's effect that runs out now calls `on_delete`, as a side's
  effect already does ("{pokemon} was freed from Wrap!").
- **An effect that hangs on its user.** Bind and Mean Look end when their
  user leaves the field or faints.
- **Damage from a move held back.** A new hook,
  `damage_from_move(battle, target, amount, user, move, said)`, can
  change a move's damage before it is taken, its words said after the HP
  (Endure). The end of turn's damage doesn't go through it.
- **A type's factor changed.** A new hook, `type_factor(type,
  defending)`, can replace a type's factor on its holder (Foresight: a
  Ghost is hit by Normal and Fighting; Smack Down: a Flying type is hit by
  Ground). It returns -1 to change nothing.
- **When it came out.** A battler keeps the turn it came out on (Mat
  Block, Protect's run of successes).
- **A move used for another.** `use_move` can skip its user's
  prevention: Mirror Move's move then spends no PP, as the reference's.

**The procedures.**

- **Protect and its kind** (`protect`):
  - **Fails, with "But it failed!",** if no one acts after its user this
    turn. A row of successes divides the chance by 3 each time:
    - 1/3, then 1/9, … down to 1/729 (`protect_divisor`, `protect_row_most`);
    - only the run since the user came out counts;
    - any of the kind counts in the run, Endure too;
    - Quick Guard and Wide Guard are never drawn, as the reference's.
  - **Mat Block** works only on its user's first turn out.
  - **Its words:**
    - "{pokemon} protected itself!" (19:517) when set, and again (19:523)
      when a move is stopped;
    - Endure: "{pokemon} braced itself!" (19:511), then "{pokemon}
      endured the hit!" (19:514);
    - Quick Guard (19:800) and Wide Guard (19:797).
  - **What each stops**, until the end of the turn:
    - Protect and Detect: every move with the `protectable` flag aimed at
      its holder;
    - King's Shield and Mat Block: the same, status moves apart;
    - Spiky Shield: as Protect, and a move with contact costs its user
      1/8 of its max HP (`spiky_shield_part`);
    - King's Shield: −1 Attack to a user with contact
      (`kings_shield_attack`);
    - Baneful Bunker: poisons a user with contact;
    - Quick Guard: a move with a raised priority;
    - Wide Guard: a move aimed at more than one Pokémon.
  - **Endure:** a move's damage that would knock its holder out leaves it
    1 HP. The end of turn's damage still can.
  - **What none of them stops:** a move without `protectable` (Mean
    Look, Block…).
- **Bind and its kind** (`bind`, 8 moves). Once it has hit, a target not
  yet bound is bound for 4 or 5 turns (`bind_turns`):
  - its words when bound: "{pokemon} was squeezed by {user}!" (19:806…)
    or "became trapped in the vortex!" (19:827…);
  - each end of turn, it loses 1/8 of its max HP (`bind_part`), with
    "{pokemon} is hurt by Wrap!" (19:372);
  - it can neither run away nor switch out;
  - when the turns run out: "{pokemon} was freed from Wrap!" (19:375);
  - it ends, silently, when its user leaves the field or faints;
  - the words' key is `wg.battle.bind.<move>`, by the bound Pokémon's
    side; the lines naming both Pokémon have one more for the player's
    Pokémon bound by a trainer's (`.by_foe`).
- **Can't flee** (`cantflee`, 7 moves): its target can neither run away
  nor switch out while its user stays on the field:
  - its words: "{pokemon} can no longer escape!" (19:875);
  - a status move fails on a Ghost;
  - a target already held: no effect, and a status move fails;
  - Fairy Lock has this procedure in the sample's data. We read the data
    as it is: it holds the foe while its user stays out.
- **Smack Down** (`smack_down`):
  - a target flying (Fly, Bounce) falls: "{pokemon} kept going and
    crashed!" (19:908), its charge lost;
  - a Flying type, or a target that just fell, is grounded: "{pokemon}
    fell straight down!" (19:1134);
  - until it leaves the field, Ground moves hit it (its Flying type
    counts ×1);
  - Thousand Arrows hits a Flying type.
- **Foresight** (`foresight`):
  - "{pokemon} was identified!" (19:369);
  - until it leaves the field, Normal and Fighting moves hit its Ghost
    type, and its evasion's stages raised no longer count;
  - said again on a target already identified, as the reference's.
- **Follow Me** (`follow_me`): it only redirects moves in a double battle.
  In a single battle it fails, as the reference's (`failing`).
- **Mirror Move** (`mirror_move`):
  - **Mirror Move:** uses the last move its target tried, this turn or
    the last, if that move is `mirrorable`.
  - **Copycat:** uses the last move tried in the battle by another
    Pokémon, unless it is in `copycat_excluded` (Protect and its kind,
    Mirror Move, Copycat, Struggle…).
  - **The move used:**
    - it says "{pokemon} used …!" again;
    - it spends no PP, and nothing stops it again (sleep, paralysis);
    - it goes in the user's history before Mirror Move does;
    - nothing to copy: "But it failed!".

**A double KO.** When the player's last Pokémon and the foe's last both
faint in one action (a recoil, Explosion), the battle is lost, as the
reference's.

Words: `protect`, `protected`, `braced`, `endured`, `quick_guard`,
`wide_guard`, `bind.<move>`, `hurt_by`, `freed`, `cant_escape_now`,
`cant_escape`, `crashed`, `fell_down`, `identified`.

### Batch 5c's choices
- A trapped Pokémon trying to run away: the player chooses again, as the
  main games and the engine's other refusals. The reference loses the
  turn without saying it failed.
- Bind says its words once, when it binds; each turn after it says "is
  hurt by". The reference repeats the binding words each turn, and its
  "is hurt by" line is never read.
- Spiky Shield takes 1/8 of the attacker's max HP, as the main games. The
  reference takes 1/8 of its current HP.
- Foresight leaves the target's evasion raised out, as the main games.
  The reference keeps it.
- A Ghost is never held, as the main games. The reference lets a Ghost
  run away, but not switch out once held by Mean Look.
- A move's added effect is drawn for each target: its chance, the status
  picked among several (Tri Attack), a fang's status or flinch. The
  reference draws once for all its targets.
  An added effect on its user (`self_stat`, `self_status`) comes once if
  one target's draw works: on several targets, its chance grows (1 − (1 −
  p)ⁿ). Nothing changes in a single battle; to look at again with double
  battles.

### Batch 5d: healing and the side

**What the engine gets first.**

- **Effects on the field.** `field_effects` holds what lies on the whole
  field (Mud Sport, Water Sport). They are in `each_effects`. The end of
  turn counts down the field's, then the sides', then the battlers', as
  the reference's (the sides' and the battlers' swapped at 5e).
- **A third type.** A battler can get a type of its own (`add_type`): it
  replaces the one added before, and goes as its Pokémon leaves the field
  or faints.
- **Two hooks of the damage.** `mod1_multiplier` now knows if the blow is
  critical (a wall lets a critical hit through), and
  `base_power_multiplier(user, target, move)` changes the power (Mud
  Sport).

**The procedures.**

- **Recover and its kind** (`heal`, 6 moves): its target gets back half
  its max HP (1 at least), "{pokemon}'s HP was restored." At full HP:
  "{pokemon}'s HP is full!" (19:896), and the move failed in its user's
  history (Stomping Tantrum doubles after it). Heal Pulse heals its target, the foe in a single
  battle.
- **Heal Bell and its kind** (`heal_bell`, 3 moves): every Pokémon of its
  user's party not fainted, on the field or not, loses its status, each
  with its own words. Refresh cures only its user's poison, burn or
  paralysis. No one to cure: "But it had no effect!" (18:70).
- **Haze** (`haze`): every Pokémon on the field, its user first, loses
  its stages: "{pokemon}'s stat changes were removed!" (19:195), for each
  one that had any. None has any: "But it failed!". Clear Smog (the
  sample gives it `haze`) hits, then its target loses its stages; it
  never fails for want of them.
- **Splash** (`splash`, 3 moves): "But nothing happened!".
- **A type added** (`add_type`): Trick-or-Treat adds Ghost, Forest's
  Curse adds Grass: "{type} type was added to {pokemon}!" (19:902). A
  Pokémon of that type already: "It doesn't affect {pokemon}…".
- **Reflect and Light Screen** (`reflect`): for 5 turns on its user's
  side (`wall_turns`; 8 with a Light Clay, `light_clay_turns`), the
  damage of physical moves (Reflect) or special moves (Light Screen) on
  that side times 0.5 (`wall_factor`), in `mod1`. A critical hit and an
  Infiltrator user go through. Raised already: "But it failed!". Its
  words when raised (18:130, 18:134) and when it ends (18:132, 18:136),
  by side. Aurora Veil (step 6b, decision 10) does both, raised in hail
  only.
- **Brick Break** (`brick_break`): once it reaches its target, it breaks
  the walls on the target's side (Reflect, Light Screen, Aurora Veil),
  each end said once, then hits. Kept off (a Ghost), it breaks nothing.
- **Mud Sport and Water Sport** (`thing_sport`): for 5 turns on the field
  (`sport_turns`), the power of Electric moves (Mud Sport) or Fire moves
  (Water Sport) times 0.5 (`sport_factor`), whoever uses them:
  "Electricity's power was weakened!" (18:120), "Fire's power was
  weakened!" (18:118), and their end (18:121, 18:119). On the field
  already: "But it failed!".

Words: `hp_full`, `no_effect_at_all`, `stats_reset`, `nothing`,
`type_added`, `reflect`, `light_screen`, `mud_sport`, `water_sport`,
each with its `.ended`; the walls' by side (`.foe`).

### Batch 5d's choices
- Brick Break breaks the walls before its blow, each end said once, as
  the main games. The reference breaks them after, and says each end
  twice.
- Refresh cures poison, burn and paralysis only, as the main games. The
  reference cures any status, sleep and freeze too.
- Clear Smog hits, then takes its target's stages, as the main games. The
  sample's data gives it `haze`, which in the reference deals no damage:
  its target loses its stages, untouched.
- Recover at full HP says "{pokemon}'s HP is full!" and fails in its
  user's history, as the main games. The reference counts it a success.

### Batch 5e: weather and terrain

**What the engine gets first.** The battle has one `weather` and one
`terrain`, each an effect (or null), in `each_effects` after the sides'.
At the end of turn they speak after the battlers' and the sides'
events, the weather first, then the terrain; then the counters (the
field's, the sides', the battlers'). Each counts its own turns: 5 with
the one it starts on (`weather_turns`, `terrain_turns`), 8 with its
rock or a Terrain Extender (`weather_rock_turns`,
`terrain_extender_turns`). Nothing is said once the battle is over.

What they do (rain on Fire and Water moves, a sandstorm's damage, a
grassy terrain's healing, a misty terrain's guard…) comes with step 6:
here they start, last and end.

**The procedures.**

- **The weather** (`weather`): Rain Dance, Sunny Day, Sandstorm, Hail.
  On the whole field, no target reached or missed:
  - "It started to rain!" (18:88), "The sunlight turned harsh!" (18:87),
    "A sandstorm kicked up!" (18:89), "It started to hail!" (18:90);
  - a sandstorm or hail says it rages at each end of turn but its last
    (18:98, 18:99);
  - on its last: "The rain stopped." (18:93), "The sunlight faded."
    (18:92), "The sandstorm subsided." (18:94), "The hail stopped."
    (18:95);
  - another weather takes its place, with its own words only, as the
    reference's;
  - the same weather already: "But it failed!", its turns kept.
- **The terrain** (`terrain`): Electric, Grassy, Misty, Psychic Terrain,
  on the whole field: their words when they start and end (60:226/227,
  60:222/223, 60:224/225, 60:346/347). Another terrain ends the one
  before, its words said, then starts. The same terrain already: "But
  it failed!".
- **Moonlight and its kind** (`heal_weather`): `heal`, by the weather:
  1/2 of the max HP with none (`heal_weather_part`), 2/3 in harsh
  sunlight (`heal_weather_sun_part`), 1/4 in another
  (`heal_weather_other_part`). At full HP, it fails as Recover does.
- **The Pledges** (`pledge`): in a single battle, a special move of 80
  with no effect, as the reference's (`basic`). Combined Pledges come
  with double battles.

Words: `rain`, `sunny`, `sandstorm`, `hail`, each with its `.ended`;
`sandstorm.raging`, `hail.raging`; `electric_terrain`, `grassy_terrain`,
`misty_terrain`, `psychic_terrain`, each with its `.ended`.

### Batch 5e's choices
- The same terrain again fails with "But it failed!", as the weather
  does. The reference says nothing and counts the move a success.
- A sandstorm and hail say they rage but deal no damage yet: what the
  weather does comes with step 6, as this plan says.
- Aurora Veil still fails in hail (decision 10; it works from step 6b).

### Batch 5f: switches and items

**What the engine gets first.**
- **A switch in the middle of a turn.** A procedure asks for one in the
  battle's `switch_requests` (`{who}`, `{who, dragged}`, `{who, away}`);
  after each action the battle makes them. The player's Pokémon leaving
  of its own (U-turn) pauses the turn: `needs()` says `replace`, and
  `replace(index)` sends the one chosen (not the one leaving, a fainted
  one or an egg), then plays the rest of the turn and its end. Until
  then `choose()` and `play_turn()` do nothing. A trainer's Pokémon, or
  one dragged out, gets one of its side drawn (the battle's seed). The
  one that comes acts no more this turn. With no one to come, nothing
  moves.
- **The held item in battle.** The battler holds `held_item` and keeps
  `kept_item`, what its Pokémon holds after the battle (`write_back()`):
  its own, unless a move took it for good or gave it one. An item
  changes hands (`battle_items.gd`'s `can_lose`) when its holder can
  fight and it is not held for good: the `battle` config's
  `held_for_good` (the mail, the Exp. Share…) and `held_by_species`
  (Giratina's Griseous Orb…), the reference's lists.

**The procedures.**
- **U-turn and Volt Switch** (`u_turn`): `basic`; once it has hit, the
  user leaves, even held (Wrap, Mean Look), as the reference's. Kept off
  (Volt Switch on a Ground type), it stays.
- **Roar and Whirlwind** (`roar`), **Dragon Tail and Circle Throw**
  (`dragon_tail`, `basic` first): the target leaves, even held, as the
  remontée expects; one of its side drawn comes, "{pokemon} was dragged
  out!" (19:848). A wild Pokémon alone, its level not above the user's,
  is blown away: the result is `blown_away`, the battle over. Roar
  fails, said, with no one to come or a wild Pokémon of a higher level;
  Dragon Tail only hits.
- **Thief and Covet** (`thief`): `basic`; once it has hit, a user
  holding nothing takes its target's item, "{pokemon} stole {target}'s
  {item}!" (19:1063 to 1069, by the two Pokémon's sides as Bind's). It
  goes back after the battle, but the player's Pokémon keeps an item
  taken from a wild one, which loses it (a wild one caught after holds
  nothing), as the reference's.
- **Trick and Switcheroo** (`trick`): the user and its target swap their
  items, "{pokemon} switched items with its target!" (19:682), then
  "{pokemon} obtained {item}." (19:685) when the user got one. It fails,
  said, when neither holds an item or one's can't change hands. Both go
  back after the battle.
- **Pluck and Bug Bite** (`pluck`): `basic`; once it has hit, the user
  eats its target's berry, "{pokemon} stole and ate its target's
  {item}!" (19:776): the berry's use as the bag's in a battle (`heal`,
  `stat_boost`…) on the user, forced as the reference's; the target
  loses it for good, the player's Pokémon too.

Words: `dragged_out`, `stole` (`.from_foe`, `.wild`, `.foe`),
`switched_items`, `obtained`, `ate_berry`.

### Batch 5f's choices
- A wild Pokémon roared away ends the battle with its own result,
  `blown_away` (the reference: the player's fleeing code). The screen
  fades out as after a win, with no words, as the reference's.
- A trainer's Pokémon leaving or coming says nothing yet: a trainer's
  words come with step 7 (7a: "sent out"; 7b: "withdrew", and who comes
  chosen by the AI).
- Trick fails when either item can't change hands (the remontée); the
  reference fails only when neither can.
- Thief's line names the two Pokémon by their sides (the remontée); the
  reference reads it by the user's side only.
- A berry asking for a move (Leppa) is eaten with no effect: its own
  rule comes with step 6's berries.
- Step 6 brings what holds an item or a switch: Sticky Hold, Suction
  Cups, a Substitute, a Mega Stone, the Red Card, the Eject Button,
  Emergency Exit, Cheek Pouch, a Rocky Helmet or Rough Skin knocking
  Thief's user out.

## Step 6 — weather, abilities and held items

The sample's Pokémon have 111 abilities and 19 held items:
- the wild ones, over their three slots (the hidden one 2 %);
- the trainers', and the event Pokémon (starters, gifts).

Only trainers hold items: the forms' `itemHeld` chances are all 0. Step 6
does those abilities and items, and what the weather and the terrain do.
The rest of the abilities and items comes later, as its own feature (see
*The steps*).

Six batches, one PR each, stacked, in this order:

| # | Batch | What | What the engine needs first |
|---|---|---|---|
| 6a | **The foundation** | abilities and items as effects, their banners, entering the field; Intimidate, Leftovers, rain and harsh sunlight on damage | the battler's ability and item effects, `each_effects` in the reference's order, the switch-in hook, the `ability` and `item` events |
| 6b | **Weather and terrain at work** | the map's weather in battle; a sandstorm's and hail's damage; sand on Rock types; Air Lock and Cloud Nine; Drizzle, Drought, Sand Stream, Snow Warning, the rocks; the moves that read the weather (Solar Beam, Thunder, Hurricane, Blizzard, Weather Ball, Growth, Moonlight's kind); the four terrains' effects | `weather_effect()`, `change_weather()`, "grounded", `sp_def_multiplier` |
| 6c | **Abilities I: entering, the end of turn, stats, damage** | Anticipation, Frisk, Schooling, Regenerator; Shed Skin, Hydration, Rain Dish, Solar Power, Speed Boost; Swift Swim, Chlorophyll, Hustle, Guts, Marvel Scale; Blaze, Overgrow, Torrent, Swarm, Steelworker, Iron Fist, Sand Force, Thick Fat, Sniper, Shell Armor, Gale Wings… | the hooks of the accuracy, the critical hit and the priority |
| 6d | **Abilities II: immunities, guards, after damage** | Levitate, Water Absorb, Volt Absorb, Sap Sipper, Storm Drain, Dry Skin, Sturdy, Oblivious; Shield Dust, Inner Focus, Own Tempo, Water Veil, Leaf Guard, Sweet Veil, Clear Body, Keen Eye; Effect Spore, Poison Point, Rattled, Weak Armor, Stamina, Moxie, Steadfast; Run Away; Mold Breaker | the hooks around damage, statuses and stats; Mold Breaker's test |
| 6e | **Abilities III: the second half** | the 55 others: Immunity, Insomnia, Vital Spirit, Corrosion, Early Bird, Magic Guard, Synchronize, Static, Flame Body, Poison Touch, Cursed Body, Gooey, Pickpocket, Magician, Anger Point, Water Compaction, Defiant, Sheer Force, Contrary, Hyper Cutter, Moody, Unburden, Sticky Hold, Damp, Trace, Arena Trap, Battle Bond, Protean, Liquid Voice, Prankster, Long Reach, Snow Cloak, Compound Eyes (in battle), Bulletproof, Soundproof, Huge Power, Water Bubble, Grass Pelt, Plus, Minus, Sand Rush, Heatproof, Heavy Metal, Battle Armor, Tinted Lens, Strong Jaw, Tough Claws, Technician, Toxic Boost, Adaptability, Stakeout, Multiscale, Flash Fire, Ice Body… | an ability changed (Trace), an item changed (`change_item`), a move's final type (Protean) |
| 6f | **Held items** | Life Orb, Choice Band, Choice Specs, Choice Scarf, Assault Vest, Focus Sash, Wide Lens, Electric Gem, Sea Incense, Sharp Beak, Big Root, White Herb, Rocky Helmet, Quick Claw, Persim Berry; Latiasite and Latiosite (a holder's own Mega Stone never changes hands); Heat Rock comes with 6b, Leftovers with 6a | a move refused (Choice, Assault Vest), the turn's order (Quick Claw), an item used up |

Each batch keeps the reference's numbers in the `battle` config, the
main games' in its comments (decision 1). Its words come from Studio's
lines through `battle_po.py`. A hook comes with the first ability or
item that needs it, so its tests and mutations come with it.

Abilities with nothing to do in a single battle or in battle:
- Illuminate (encounters, feature 31);
- Honey Gather (its Honey at the battle's end comes with 6e);
- Telepathy (doubles, step 8);
- Plus and Minus (doubles);
- Compound Eyes and Super Luck on the wild Pokémon's held items belong to
  the encounters (feature 31), not here.

### Batch 6a: the foundation

**`battle.gd` first makes room.** It has 983 of its 1000 lines. The
batch's first commit changes nothing: `each_effects`, sending out and
the hooks of `hurt` move to a preloaded helper, `battle_field.gd`
(static functions taking the battle first, as `battle_statuses.gd`).

**An ability and an item are effects.**
- The battle service registers them by symbol, as the procedures:
  `register_effect(kind, symbol, script)`, `kind` `ability` (a
  `WgAbilityEffect`) or `item` (a `WgItemEffect`). The engine's are in
  `battle/abilities/` and `battle/items/`, listed in `own_effects.gd`.
- The battle makes a battler's effect when first asked
  (`battle_field.gd`'s `ability_of()`, `item_of()`), kept on the battler
  (`ability_effect`, `item_effect`). It makes it again when the symbol
  changes (Trace, Thief, an item used up).
- Suppression (Gastro Acid) and items that can't be used (Klutz, Embargo,
  Magic Room) come with the first of them that the sample needs.
- An ability or item with no effect has none: nothing happens, silently,
  as the reference's (many have nothing to do in battle).
- Neither counts down.

**`each_effects` in the reference's order.**
1. The battlers, each once, by their raw speed, fastest first. A tie
   is drawn (the battle's generic draw), as for the actions. The
   reference leaves it to its sort, in no set order; the main games are
   said to draw a speed tie when ordering the end of turn and the
   switch-ins (not checked against a source). The draw is only made on
   a tie, so it also happens in a move's hooks (damage, accuracy) when
   the user and its target tie. The end of turn takes this one instead
   of drawing for every battler each turn: a seeded battle's draws
   shift from step 6a on.
   For each battler:
   1. its volatile effects;
   2. its status.
2. The sides.
3. The weather.
4. The terrain.
5. The field.
6. The battlers' abilities, in the same order.
7. Their items.

The end of turn keeps the order of its kinds (step 1); its battlers' tie
is now drawn here.

**Entering the field (`on_switch_event(battle, who, with)`).**
- At the start, once both are out, each battler gets the hook, fastest
  first by its effective speed. A tie is drawn, as above (the
  reference's sort sets no order).
- After each switch or replacement, `who` (leaving) and `with` (coming)
  get the hook, after the send-out words:
  - a choice;
  - U-turn;
  - Roar;
  - a fainted one replaced.
  `with`'s effects are asked; a fainted `with`'s ability and item are not.
- At the end of a turn, the foe is replaced before the player's Pokémon,
  as the reference's and as the engine already does.

**The banners.**
- The logic writes `ability` (the battler, the ability) and `item` (the
  battler, the item). The item is read before it is used up.
- The engine's screen shows a small bar by the Pokémon's own bar: the
  Pokémon's name and its ability's (or item's) name.
  - It slides in for 0.1 s, stays 1.2 s and slides out for 0.1 s, as the
    reference's.
  - It doesn't wait: the next event plays at once.
  - It plays the `ability` sound (Studio's `ability`, the reference's
    `effect_activation_se`).
- Step 9 brings Studio's pictures (`battle/ability_bar_*`).

**Intimidate**, the first ability:
1. On entering, its banner.
2. Each foe on the field in front gets −1 Attack, through
   `change_stage` with the holder as launcher, so the guards act (Clear
   Body later, the Mist).
3. A foe behind a Substitute will be skipped once the engine has
   Substitute (the main games; the reference's guards against moves
   only).
4. "{pokemon}'s Attack fell!" (19:90) is said as any drop.
5. A foe with Own Tempo, Oblivious, Inner Focus or Scrappy shows its own
   banner and keeps its Attack, with no words (the reference's
   generation 8 rule). These abilities come with 6d.

**Leftovers**, the first item: at the end of turn, a holder below its
max HP and not under Heal Block:
- heals 1/16 of its max HP (at least 1);
- says "{pokemon} restored its health using its {item}!" (19:914);
- shows no banner and is not used up, as the reference's.

**Rain and harsh sunlight on damage** (`mod1_multiplier` of the weather):
- rain: Water ×1.5, Fire ×0.5;
- sun: Fire ×1.5, Water ×0.5.
They read the move's final type.

Words: `wg.battle.restored_with_item` (19:914, Leftovers and later Black
Sludge). The banner shows the ability's or the item's own name.

### Batch 6b: weather and terrain at work

**The map's weather starts the battle.**
- The battle takes the weather shown on the map (`WgWeather.category`):
  - `rain`;
  - `hail` (Studio's snow);
  - `sandstorm`;
  - `sun`.
  `fog` and `none` give no weather.
- It lasts as long as the battle and says nothing at the start, as the
  reference's.
- The map keeps its weather after the battle; the reference loses it.
- `play()` sets it on the setup, as it sets the player's name.
  `start_wild` is left alone.

**`weather_effect()`** is the weather the battle feels:
- none while a battler on the field has Air Lock or Cloud Nine;
- every reading goes through it: damage, abilities, moves, Moonlight's
  kind.
- The raw weather still counts its turns.

**`change_weather(name, turns, by)`**, for moves and abilities:
1. the same weather already: the move fails, an ability says nothing;
2. else the new weather starts, with its words;
3. it lasts 5 turns, 8 with its rock (`weather_turns`,
   `weather_rock_turns`).

**Sandstorm and hail.**
- At the end of turn, the weather says it rages (18:98, 18:99).
- Then each battler that isn't exempt loses 1/16 of its max HP (at least
  1), with its own line: "{pokemon} is buffeted by the sandstorm!"
  (19:396…). The reference has the line and doesn't say it.
- Exempt from a sandstorm:
  - Rock, Ground and Steel types;
  - Magic Guard, Sand Veil, Sand Rush, Sand Force, Overcoat;
  - the Safety Goggles;
  - anyone out of reach (Dig, Dive).
- Exempt from hail:
  - Ice types;
  - Magic Guard, Ice Body, Snow Cloak, Overcoat;
  - the Safety Goggles;
  - anyone out of reach.
- In a sandstorm, a Rock type's Special Defense is ×1.5 against special
  moves (`defense_multiplier`).

**The weather's abilities.** On entering, with a banner (none when the
weather doesn't change); 5 turns, 8 with the rock:
- Drizzle;
- Drought;
- Sand Stream;
- Snow Warning: hail, as the reference's (Studio has no snow).

**The moves that read the weather.**
- Solar Beam and Solar Blade:
  - no charging turn in harsh sunlight;
  - half power in rain, a sandstorm or hail.
- Thunder and Hurricane:
  - never miss in rain;
  - accuracy 50 in harsh sunlight.
- Blizzard never misses in hail.
- Weather Ball: power 100 and the weather's type.
- Growth: +2 in harsh sunlight.

**Grounded.** A battler is grounded unless:
- it is of Flying type;
- it has Levitate (unless Mold Breaker, 6d);
- it holds an Air Balloon;
- it is under Magnet Rise or Telekinesis.
Gravity, Ingrain, Smack Down and an Iron Ball ground it again. The
terrains and, later, the spikes read it.

**The terrains**, on grounded battlers:
- Electric: a grounded user's Electric moves ×1.5; no falling asleep;
- Grassy:
  - a grounded user's Grass moves ×1.5;
  - 1/16 of the max HP healed at the end of turn;
  - Earthquake, Bulldoze and Magnitude halved against a grounded target
    (the reference tests the user, and never halves them);
- Misty: no new status; Dragon moves ×0.5 against them;
- Psychic: a grounded user's Psychic moves ×1.5; no priority move hits
  them.
×1.5 is the reference's (`terrain_boost`; the main games today: 1.3).

**As built (6b).**
- The map's weather: `WgBattlesService.play()` reads the category of the
  weather shown (`WgWeatherService.weather()`), on a map outside only
  (none is shown inside). A game's weathers need their `category`; the
  Sample has no weather resource yet, so its battles start with none
  until it has some.
- `battle_field.gd` holds `weather_effect()` and `weather_felt()` (the
  weather felt, none under Air Lock or Cloud Nine), `is_grounded()` and
  `on_terrain()` (grounded and not out of reach). `battle.gd` is at its
  20 public methods, so they are not on `WgBattle`.
- The weather effect keeps a `felt` flag, set each time the effects are
  asked: its hooks don't get the battle.
- `effects/weather.gd`'s `start(battle, name, user)` starts a weather for
  Rain Dance and its kind and for Drizzle and its kind (5 turns, 8 with
  the rock); the map's never ends (`turns` below 0).
- The damage formula asks a new hook, `defense_multiplier(user, target,
  move, stat)` (`sp_def_multiplier` until 6c), on both, after the
  defense's stat modifiers.
- Air Lock and Cloud Nine say "The effects of the weather disappeared."
  on entering even with no weather, as the reference's.
- Solar Beam's half power is rounded down (the reference keeps the
  fraction: Solar Blade 62 instead of 62.5).
- Weather Ball plays a copy of itself with the weather's type and power
  100: immunities, damage, effectiveness and the weather's factors read
  it.
- Growth: each of its stats +1, +2 in harsh sunlight.
- A terrain keeps a weak reference to its battle, for `terrain_boost` and
  Gravity: its hooks don't get the battle either.
- A terrain's words for a status kept out are said for a status move
  only (an added effect's is kept out unsaid); Misty Terrain says Mist's
  line (19:845), as the reference's.
- Aurora Veil (decision 10): `reflect`'s third wall, failing out of hail
  felt; `effects/wall.gd` keeps a weak reference to its battle (from 6c
  `current_battle`) to look for Reflect or Light Screen on its side,
  which take their category instead. Its four keys are the engine's
  (`05b-text-keys.md`, no Studio line).

### Batch 6c and 6d: the abilities read by the first half

Each ability is ported method by method from the reference's class, with
its banner and words (the reading: `~/.wg_work/step6/lot-talents-1.md`).

Hooks added, with the first ability needing each:
- `on_post_action_event` (Water Veil, Oblivious);
- `on_post_damage`, `on_post_damage_death` (Effect Spore… Moxie);
- `on_post_status_change` (Steadfast);
- `on_stat_change_post` (Rattled);
- `on_damage_prevention` (Storm Drain, Dry Skin, Sturdy);
- `on_move_ability_immunity` (Levitate, Oblivious, Sturdy: "It doesn't
  affect {pokemon}…" 19:210);
- `chance_of_hit_multiplier` (Hustle, Sand Veil, Keen Eye);
- `prevent_critical_hit` (Shell Armor: no number drawn);
- the critical hit's factor (Sniper, ×2.25);
- `on_move_priority_change` (Gale Wings);
- `on_flee_passthrough` (Run Away).

**Mold Breaker** is the attacker's test, not a hook:
- each ability that can be ignored asks the launcher
  `ignores_abilities()`;
- the attacker's banner shows once a move, the first time the test is
  reached;
- the flag is cleared when the move starts.

**As built (6c).** Batch 6c brings Mold Breaker and the abilities that
need no new hook (30). Batch 6d brings the new hooks with the abilities
that read them: an ability lands whole, so Hustle, Keen Eye, Water Veil,
Dry Skin, Sturdy and Oblivious wait for 6d.
- Mold Breaker, Teravolt and Turboblaze: their banner and "{pokemon}
  breaks the mold!" (19:442) on entering. The test is
  `battle_abilities.gd`'s `breaks_the_mold(battle, launcher)`: false
  with no launcher. Its banner shows the first time it is asked in a
  move, and the holder's `on_move_prevention_user` clears it.
- An effect knows its battle (`current_battle`, held weakly), set when
  an ability or an item is made; a terrain and a wall set it too. The
  hooks that aren't given the battle read the weather through it
  (`weather_of()`: none under Air Lock).
- On entering:
  - Anticipation: "{pokemon} shuddered!" (19:436), once a foe, for a
    super effective move (status moves too) or a one-hit KO move.
  - Frisk: the first foe holding an item, "{pokemon} frisked {target}
    and found its {item}!" (19:439). The French line's article code is
    left out.
  - Regenerator: 1/3 of the max HP back on leaving, unsaid.
- At the end of turn:
  - Shed Skin: cures when `battle.random` draws 0.66 or more, drawn only
    with a status.
  - Hydration: cures in the rain.
  - Rain Dish: 1/16 back in the rain.
  - Solar Power: Special Attack ×1.5 in the sun, and 1/8 lost there,
    unsaid.
  - Speed Boost: a stage of Speed, but not on the turn the holder came
    onto the field, by any switch. The reference spares only a switch
    chosen.
- The power multipliers:
  - Blaze, Overgrow, Torrent, Swarm (at 1/3 of the max HP or less) and
    Steelworker (always) give their type's moves ×1.5.
  - Iron Fist gives the `punch` flag's moves ×1.2.
  - Sand Force gives Steel, Rock and Ground moves ×1.3 in a sandstorm.
  - Thick Fat halves Fire and Ice moves against the holder.
- The stats:
  - Swift Swim and Chlorophyll double Speed in their weather; the turn's
    order reads it.
  - Guts gives Attack ×1.5 with a status, and a burn no longer halves
    the damage (`burn.gd`).
  - Marvel Scale gives Defense ×1.5 with a status, through
    `defense_multiplier(user, target, move, stat)`. This is 6b's
    `sp_def_multiplier`, renamed; it now knows the stat hit, so
    Psyshock meets Marvel Scale and not the sandstorm.
- Taking a move, through `on_move_prevention_target`:
  - Water Absorb and Volt Absorb heal 1/4 ("…'s HP is full!" when full),
    status moves too.
  - Sap Sipper gives a stage of Attack for a Grass move, but not for
    Aromatherapy.
  - These act before accuracy, as the engine's prevention does; the
    reference tests accuracy first.
- The guards:
  - Clear Body: "{pokemon}'s stats were not lowered!" (19:198), with no
    launcher too (the reference lets Sticky Web through).
  - Shield Dust: a damaging move's added effects, a status (but
    confusion) or a stage, its banner only.
  - Inner Focus: flinching, with a launcher.
  - Own Tempo: confusion, even with no launcher (19:357).
  - Leaf Guard: in the sun, each major status with its words; Rest and
    no launcher too.
  - Sweet Veil: sleep on its side, with a launcher (19:1186).
  - Rest's and Yawn's own checks against Sweet Veil wait for those
    moves.

**Batch 6d, as planned.** Two pull requests, each ability whole in one:
- 6d, reaching and running: Hustle, Sand Veil, Keen Eye, Shell Armor,
  Battle Armor, Sniper, Gale Wings, Run Away, Levitate, Sturdy,
  Oblivious, Water Veil, Storm Drain, Dry Skin;
- 6d', after the blow: Effect Spore, Poison Point, Rattled, Weak Armor,
  Stamina, Moxie, Steadfast, then Schooling (forms in battle).

`battle_effect.gd` is the class a game's own abilities and items extend:
it keeps a hook per moment of a battle, past 20 public methods (a
`gdlint: disable` says so). Only the hooks nothing existing can carry
are new, under the reference's names where they fit:
- `chance_of_hit_multiplier(user, target, move)`: Hustle (×0.8 for its
  physical moves), Sand Veil (×0.8 against it in a sandstorm). Not on a
  move that can't miss, and not on a one-hit KO's own chance;
- `prevents_critical_hit(user, target, move)`: Shell Armor and Battle
  Armor; asked before the critical hit's draw (none drawn), and by the
  always-critical moves too;
- `move_priority(user, move, priority)`: Gale Wings (+1 to a Flying
  move at full HP); the turn's order, Psychic Terrain and Quick Guard
  read one helper;
- `on_flee_passthrough(battle, battler)`: Run Away; asked after a
  trainer's battle and a battle with no running refuse, before what
  holds the battler; no draw, the tries untouched, "{pokemon} fled from
  battle!" (19:767) instead of "You got away safely!";
- `on_move_ability_immunity(battle, user, target, move)`: Levitate
  (Ground moves but status moves), Sturdy (one-hit KO moves), Oblivious
  (Attract, Captivate, Taunt); asked first in `reach()`, status moves
  too, "It doesn't affect {pokemon}…" (19:210);
- `on_post_action_event(battle)`: Water Veil cures a burn after each
  action.

Folded into what exists:
- Sniper and Keen Eye's evasion read the user's ability where the
  damage and the chance are counted, as Infiltrator and Foresight;
- Sturdy's survival at 1 HP is `damage_from_move()`, as Endure: its
  banner and "{pokemon} endured the hit!" (19:514) after the HP;
- Storm Drain is Sap Sipper's (Water, Special Attack), Dry Skin's Water
  is Water Absorb's: `on_move_prevention_target`, before accuracy;
- Dry Skin's Fire ×1.25 is `base_power_multiplier()`, its end of turn
  1/8 back in the rain (said; silent when full) or lost in the sun;
- Keen Eye's guard is `on_stat_decrease_prevention()`, "{pokemon}'s
  accuracy was not lowered!" (19:207); Water Veil's is
  `on_status_prevention()`, "{pokemon} cannot be burned!" (19:270), and
  on entering it cures a burn.

Choices:
- Mold Breaker breaks Sturdy (both halves) and Dry Skin (all of it), as
  the main games. The reference tests it only for Sturdy's survival.
- Storm Drain and Dry Skin take Water status moves too (Soak), as the
  main games. The reference takes damaging moves only.
- Water Veil guards with no launcher too, as Clear Body and Leaf Guard.
- Weak Armor's Speed is +1, the reference's (decision 1's numbers).
- Telepathy guards against an ally's moves: the engine has one battler
  a side, so it waits for double battles.
- Oblivious's cures after an action wait for Attract and Taunt's
  effects, which the engine doesn't have yet.

**As built (6d).** As planned, with these details:
- `battle_formulas.gd`'s `chance_of_hit()` now takes the battle; Keen
  Eye's user counts the target's evasion as 0, then each effect of the
  user and the target multiplies the chance. A one-hit KO's own chance
  (`ohko.gd`) asks none.
- `critical_prevented()` is asked before the draw (none drawn) and by
  `full_crit.gd`.
- `battle_field.gd`'s `priority_of(battle, user, move)` folds each
  effect's `move_priority()` over the move's priority; the turn's order,
  Quick Guard and Psychic Terrain read it.
- `reach()` asks `on_move_ability_immunity()` of the target's effects
  after the types' immunity, never on a move its user aims at itself.
  Levitate shows no banner, as the reference's. It keeps Ground moves
  off even when grounded (Gravity, Smack Down, Iron Ball), as a Flying
  type does here: the reference lifts both then, which waits for one
  change of the types' factors.
- Run Away's words are "{pokemon} fled from battle!" (19:767), with its
  banner; Keen Eye's, "{pokemon}'s accuracy was not lowered!" (19:207).
- Oblivious keeps off Attract, Captivate and Taunt, as the main games.
  The reference gives it Aroma Veil's list (Encore, Torment, Heal Block
  and Disable, not Captivate).

**Batch 6d', as built.** The abilities read after a blow or a status,
under the reference's hook names:
- `on_post_damage(battle, target, lost, launcher, move)` and
  `on_post_damage_death(...)`: asked of the user's and the target's
  effects after each blow of a move (`hurt_by_move()`, each hit of a
  multi-hit move, a one-hit KO), the first if the target stands, the
  second if it fainted. The end of turn's losses don't ask them.
- `on_post_status_change(battle, status, target, launcher, move)`:
  asked of the target's effects once a status, confusion or a flinch is
  given.
- `battle_statuses.gd`'s `can_have(target, status)` says, silently,
  whether a status could be given (alive, none yet, not a type it never
  reaches); `battle_field.gd`'s `can_go_on(battle)`, whether both sides
  still have a Pokémon able to fight.

The abilities, as the reference's, each with its banner first:
- Stamina: a stage of Defense after a damaging move of another; nothing
  at +6.
- Weak Armor: a physical move of another takes a stage of Defense and
  gives one of Speed (+1, the reference's; decision 1's numbers).
- Rattled: a Ghost, Dark or Bug move of another gives a stage of Speed;
  Intimidate lowering its Attack does too (`intimidate.gd`), not when
  its Attack doesn't fall.
- Effect Spore: a contact move of another, the user standing, draws 0
  to 9: 0 poison, 1 sleep, 2 paralysis. Not drawn against a Grass type,
  Overcoat or Safety Goggles; nothing said when the status drawn can't
  be had.
- Poison Point: a contact move of another poisons its user 3 times in
  10, drawn only when it could be poisoned.
- Steadfast: a stage of Speed as it is made to flinch; a flinch is given
  only before its holder acts, so it always flinches then.
- Moxie, Chilling Neigh (Attack) and Grim Neigh (Special Attack): a
  stage when its move makes a foe faint and the battle goes on; nothing
  at +6.

Schooling, a form changed in battle, is its own pull request after
this one.

**Batch 6d'', as built: Schooling.** A battler has its own `form`, its
Pokémon's at first. `WgBattler.change_form(form)` gives it that form's
types and stats but HP; its weight, its picture and a level's refresh
follow it. Its Pokémon keeps its own form: nothing is written back, so
the party, a capture and the experience see form 0, as the reference's
recalibration at the end of a battle. A `form` event tells the screen,
which shows the new picture at once.

Schooling (`schooling.gd`), as the reference's Zen Mode rule: on entering
and at each end of turn, at level 20 or more with a quarter of its HP or
more, form 1, else form 0. A change shows its banner, the `form` event,
then "{pokemon} formed a school!" (59:1864) or "{pokemon} stopped
schooling!" (59:1868). The reference points at lines 18:288 and 18:289,
which the sample's file 18 doesn't have. Leaving the field, form 0 with
only the `form` event. Zen Mode and Shields Down can take the same
rule; no Pokémon of the sample has them.

### Batch 6e: the abilities read by the second half

As 6c and 6d (the reading: `lot-talents-2.md`). Five pull requests,
stacked, by what the engine needs:
- 6e: the abilities the hooks of 6a to 6d' already carry;
- 6e': those after a blow or a status (Static, Flame Body, Poison Touch,
  Gooey, Water Compaction, Synchronize, Anger Point; the critical hit
  known after the blow);
- 6e'', in two pull requests:
  - 6e''a, the damage: `mod3_multiplier` (Strong Jaw, Tinted Lens), an
    attack multiplier by move (Water Bubble, which also keeps burns
    off), Technician on the move's real power, Sheer Force, Flash Fire;
  - 6e''b, the stages and leaving: a change turned or answered
    (Contrary, Defiant), Magic Guard, Arena Trap;
- 6e''': an ability changed (`change_ability`, with the new one
  entering: Trace); an item changed (`change_item(battler, item,
  launcher, move)`, with its hooks before and after: Pickpocket,
  Magician, Unburden, Sticky Hold); a move's final type
  (`on_move_type_change`: Protean, Liquid Voice); Battle Bond if the
  sample has its form.

Plus and Minus do nothing in a single battle; what abilities do outside
a battle (the party's first Pokémon) is not this step.

**Batch 6e, as built.** Twenty-five abilities, as the reference's, each
with its banner unless said:
- Immunity, Insomnia and Vital Spirit (`status_immunity.gd`): their
  statuses kept off ("{pokemon} cannot be poisoned!", "{pokemon} stays
  awake!"), with no launcher too; one given anyway (a mold breaker's)
  cured on entering and after each action, with its cure's words;
- Hyper Cutter (`keen_eye.gd`'s table): another's move can't lower its
  Attack, "{pokemon}'s Attack was not lowered!" (19:201);
- with no banner: Huge Power (Attack × 2), Toxic Boost (Attack × 1.5
  while poisoned), Grass Pelt (the Defense a move hits × 1.5 on Grassy
  Terrain, `defense_multiplier`), Sand Rush (Speed × 2 in a sandstorm,
  which spares it);
- with no banner, a move's power: Tough Claws (contact × 1.3), Stakeout
  (× 2 on a target that came out this turn), Heatproof (Fire × 0.5 on
  it, its burn halved), Multiscale (× 0.5 at full HP); Adaptability
  (same type × 2, in `damage()`);
- with no banner: Heavy Metal (`weight()` × 2, not for a mold breaker's
  Low Kick or Heavy Slam), Compound Eyes (accuracy × 1.3), Snow Cloak
  (× 0.8 in hail, which spares it), Prankster (status moves +1 priority;
  "It doesn't affect {pokemon}..." on a Dark type of the other side);
- Bulletproof and Soundproof (`flag_guard.gd`): the `ballistic` or
  `sound` moves of another, status ones too, don't affect it;
- Ice Body (`rain_dish.gd`'s table): 1/16 of its max HP at the end of
  turn in hail;
- Moody: at the end of turn, +2 to a stat drawn among those under +6,
  accuracy and evasion too, then -1 to another drawn among those above
  -6;
- with no banner: Early Bird (its sleep drawn, then halved), Corrosion
  (its launcher poisons Poison and Steel types), Damp (Explosion and
  Self-Destruct fail while a Pokémon with Damp is on the field, "But it
  failed!"), Long Reach (`makes_contact()`: its moves touch nothing,
  for Effect Spore, Poison Point, Spiky Shield…).
Mold Breaker ignores Immunity, Insomnia, Vital Spirit, Hyper Cutter,
Grass Pelt, Heatproof, Multiscale, Heavy Metal, Snow Cloak, Bulletproof,
Soundproof and Damp.

**Batch 6e', as built.** After a blow or a status, as the reference's,
each with its banner:
- Static and Flame Body (`poison_point.gd`'s table): a contact move of
  another, the holder standing, paralyzes or burns its user 3 times in
  10, drawn only when it could have that status;
- Poison Touch: the holder's contact move, both standing, poisons its
  target 3 times in 10, then "It poisoned {pokemon}!" (19:472) once given (the
  reference says it after a refusal too);
- Gooey, Water Compaction and Anger Point (`blow_stage.gd`): a contact
  move's user -1 Speed (no launcher: Clear Body keeps it); +2 Defense
  after a Water move; Attack to +6 after a critical hit, which
  `after_blow()` keeps in the target's `critical_taken`. Nothing, unsaid,
  when that stage can't move;
- Synchronize: poison, bad poison, paralysis or a burn given by another
  is given back, "It is completely synchronized with {pokemon}!"
  (19:1159), then the status or its refusal's words.
Cursed Body needs a move disabled (Disable's effect, the choice refused):
it comes with 6f's Choice items, which refuse a move too.

**Batch 6e''a, as built.** Three hooks of the damage, as the reference's:
- `attack_multiplier(user, target, move, stat)`, the attack a move hits
  with, beside `defense_multiplier()` (the reference's
  `sp_atk_multiplier`); `stat_modifier()` stays for a stat alone;
- `base_power_multiplier()` is also given the move's own power on that
  target (`power_of()`), before any effect: the order of the effects
  (by speed) changes nothing;
- `mod3_multiplier(user, target, move, effectiveness)`, after the
  types' factors, each rounded down (`mod3()` of the formulas).

Abilities, no banner unless said:
- Strong Jaw: biting moves (`bite` flag) × 1.5 in mod3;
- Tinted Lens: moves not very effective × 2 in mod3;
- Technician (`power_factor.gd`): moves of 60 power or less × 1.5, their
  own power (Low Kick's on that target; the reference reads the data's);
- Water Bubble (`water_bubble.gd`, on `status_immunity.gd`): Water moves
  hit with twice the attack; Fire moves on it × 0.5 unless a mold
  breaker's (the reference halves its defense, which doubles them);
  burns kept off and cured, with "{pokemon} cannot be burned!" (19:270);
- Sheer Force: `has_added_effect()` of the move's procedure (the
  reference's `can_be_boosted?`: statuses on the target, poison, bad
  poison, sleep, freezing, paralysis, a burn, a flinch or confusion; or
  stages all lowering the target's, or all raising the user's) gives
  × 1.3 to the holder's move, which then gives none of its statuses or
  stages; its draw still made, its own effect (Wrap, U-turn) kept;
- Flash Fire: a Fire move of another, before its accuracy, doesn't
  reach the holder: its banner, the holder thawed, "The power of
  {pokemon}'s Fire-type moves rose!" (19:427), then "But it failed to
  affect {pokemon}!" (19:24) once fed; its Fire moves × 1.5 (mod1) until
  it leaves the field.

**Batch 6e''b, as built.** Two hooks of `change_stage()`, as the
reference's: `on_stat_change()` turns the stages first, before the
bounds and the preventions; `on_stat_change_post()` is told once a stage
changed, by how much. `_held()` also asks the foes' effects on the field;
Wrap's and Mean Look's `escape_refusal()` answer only for their holder.
- Contrary: every change of the holder's stages turned, its own moves'
  too, its banner each time; unless the launcher breaks the mold.
- Defiant: a stage of the holder lowered by a foe or by no one (Gooey):
  its banner, Attack +2; not its own drops, nor an ally's, nor one kept
  off.
- Magic Guard (`hurt_indirectly()` of `battle_abilities.gd`, no
  script): no HP lost to poison (bad poison's count still grows), a
  burn (its halving stays), Wrap, recoil, Jump Kick's crash, Spiky
  Shield, a sandstorm or hail (already spared). Not kept off: confusion,
  Explosion, its own Solar Power. Life Orb and the other items: 6f.
- Arena Trap: a foe on the ground (not Flying, Levitate, a Ghost) can
  neither switch out nor run away while the holder is on the field: its
  banner, "{pokemon} can't escape!" (19:878); Run Away still gets away.

**Batch 6e''', in two pull requests.** 6e'''a, an item changed; 6e'''b,
stacked on it, an ability or a move's type changed (Trace, Protean,
Liquid Voice, Battle Bond).

**Batch 6e'''a, as built.** One way for a battle to change a held item,
as the reference's `change_item`:
- `change_item(battle, battler, item, launcher, move)` in
  `battle_items.gd` sets `held_item` (&"": none), then asks the effects
  of the battler and of the launcher `on_post_item_change(battle, target,
  item, launcher, move)`. Thief, Trick and Pluck go through it, and so
  will an item used up (6f): nothing else writes `held_item` in a battle.
- `steal(battle, taker, victim, launcher, move)`: the victim's item to the
  taker, then none to the victim, each by `change_item()`; the player's
  Pokémon keeps one taken from a wild one (`kept_item`), any other goes
  back after the battle. Thief, Pickpocket and Magician share it.
- `can_lose(battle, holder, launcher)`: `launcher` always given (the
  holder itself when it gives its own item, as Trick's user). Sticky
  Hold keeps the item from any other launcher, unless it breaks the
  mold; no banner, the move's own failure said.
- Pickpocket: a contact move of another hit the holder, holding
  nothing; the user, standing, can lose its item, and its Sheer Force did
  not take the move's added effects off: the holder's banner, "It stole
  {pokemon}'s {item}!" by the user's side (19:460-462), the item taken.
- Magician: the holder's move hit another, the holder holding nothing
  and standing, the target can lose its item; not when the move's
  recoil would knock the holder out, nor when a contact move meets a
  Rocky Helmet that would. Its banner, Thief's words (19:1063-1068).
- Unburden: once the holder's own item is taken or used up, its Speed ×2
  (`stat_modifier`, read by the turn's order), with its banner; given an
  item again, or leaving the field, no more.

The effects of a blow are asked in the battlers' order (by raw Speed): a
faster Magician takes the item, then a Pickpocket target takes it back;
a faster Pickpocket target, holding an item, does nothing.

**Batch 6e'''b, as built.** An ability changed, a move's type at use,
a form won by a knock-out:
- `change_ability(battle, battler, ability)` of `battle_abilities.gd`
  sets the battler's ability (its effect made anew), then, if it
  changed, the new one comes in as on entering (`on_switch_event(battler,
  battler)`: a traced Intimidate scares). The battler's Pokémon keeps its
  own. `ability_name(battle, id)` names an ability in the words, by the
  game's abilities (`WgBattlesService.abilities`, given by the engine),
  else by its id.
- Leaving the field (`enter()` of `battle_field.gd`, once the leaving
  battler's effects acted: a traced Regenerator heals it), a battler has
  its Pokémon's ability and its form's types back, as the reference's
  (`reset_states` after the switch's events).
- Trace: as the holder comes onto the field, a foe on the field whose
  ability can be copied (none, Trace, Battle Bond, Schooling, Wonder
  Guard, Illusion, Imposter, Forecast… can't, as the reference's list)
  gives it: the holder's banner, the new ability's banner, "It traced
  {pokemon}'s {ability}!" by the foe's side (19:381-383), then the
  change, the new ability coming in. One foe drawn among several; no
  draw with one. No foe to copy: nothing, and no new try later, as the
  reference's.
- The move played: `use_move()` has `played()` of `battle_field.gd` make
  it, then the procedure plays it; the user's history keeps the move
  used. The procedure gives its own (`played_move()`: Weather Ball's
  copy, which used to be made in its `proceed()`); then the effects of
  the user and its targets, by raw Speed, may change its type
  (`on_move_type_change(battle, user, targets, move, type)`), in a copy,
  never the game's move; then they are told before its immunities and
  accuracy (`on_pre_accuracy_check(battle, user, targets, move)`), as
  the reference's. A move finding no target is not played.
- Liquid Voice: the holder's sound moves are Water. The reference also
  turns the foe's sound moves on the holder, and its Flash Fire, Water
  Compaction and type-boosting items read the move's base type; here
  every effect reads the move played.
- Protean: before the accuracy of each of its moves but Mirror Move (the
  move it calls changes it), the holder takes the move's type as played
  as its only type (a type a move added gone), unless it already has
  that one alone; a typeless move (Struggle) changes nothing. Its
  banner, then "{pokemon} transformed into the {type} type!"
  (19:899-901).
- Battle Bond: the holder's move knocked a foe out, the holder standing,
  the battle going on, the holder in form 0 and its species having a
  form 1: its banner, then form 1 (`change_form()`, the `form` event),
  no words. Leaving the field standing, it keeps its form. Knocked out in
  form 1 (by a blow, or seen as it is replaced), back to form 0,
  silently, and never again this battle.

### Batch 6f: held items

Each item ported from its class (the reading: `lot-objets.md`). It
brings:
- `mod2_multiplier` (Life Orb);
- the gems: `mod3_multiplier` (from 6e''a), as their damage is
  reckoned;
- `on_move_disabled_check`: the player's choice, the AI's filter, and
  Struggle when nothing is left (Choice items, Assault Vest);
- the turn's order with Quick Claw: "{pokemon} moved first thanks to its
  Quick Claw!" before its action;
- `on_pre_drain` (Big Root);
- Cursed Body (step 6e'): a move of another that hit the holder
  disabled 3 times in 10, with Disable's effect;
- an item used up: `held_item` emptied by `change_item()` (6e'''a, so
  Unburden sees it), `kept_item` too, as the reference's;
- a Mega Stone never changes hands from its own species.

**Batch 6f, in two pull requests.** 6fa, the items of a blow; 6fb, the
items of a choice and of the turn, with Cursed Body. Each item as the
reference's class, but where *Step 6's choices* say otherwise.

**Batch 6fa, as built.** The items a blow reads, and an item used up:
- An item used up goes through `use_up(battle, holder)` of
  `battle_items.gd`: `change_item()` to none (Unburden sees it), and
  `kept_item` emptied too when it was that item: lost after the battle,
  as the reference's. Pluck eats a berry through it.
- A hook `mod2_multiplier(user, target, move)` of the effects of the
  user and the target, after the critical hit and Sniper, before the
  random factor, as the reference's `calc_mod2`.
- Life Orb: the holder's moves × 1.3 (`mod2_multiplier`); a blow it
  dealt with a move (not to itself; not under Sheer Force's boost; not
  with Magic Guard) marks it, standing or not; after the action
  (`on_post_action_event`), the holder still on the field loses 1/10 of
  its max HP, at least 1, "{pokemon} is hurt by its {item}!"
  (19:1044-1046), the mark cleared: once for a multi-hit move. Not once
  the battle is over; leaving the field clears the mark. No banner.
- Choice Band, Choice Specs, Choice Scarf: Attack, Special Attack, Speed
  × 1.5 (`stat_modifier`, after the stage, kept on a critical hit).
  Assault Vest: Special Defense × 1.5. Their refusals: 6fb.
- Wide Lens: the holder's moves' chance to hit × 1.1
  (`chance_of_hit_multiplier`).
- Sea Incense, Sharp Beak: the holder's Water, Flying moves × 1.2 in
  power, by the type played (`base_power_multiplier`).
- Electric Gem: the holder's damaging Electric move (played type) as
  its damage is reckoned (`mod3_multiplier`): the item's banner, the gem
  used up, × 1.3; the next blow (a multi-hit move's, another target's)
  finds no gem, as the reference's. On a miss, an immunity, a
  status move or a one-hit knock-out, no damage reckoned: nothing shown,
  the gem kept.
- Focus Sash: a move's blow that would knock out the holder at full HP
  leaves it 1 HP (`damage_from_move`, so after Sturdy), the sash used up
  at once: a Magician finds none. After the HP fall, the item's banner,
  "{pokemon} endured the hit!" (19:514-516, Endure's
  `wg.battle.endured`), then what the change tells (Unburden's banner).
  Not on poison, weather, recoil; one blow of a multi-hit move only.
- Rocky Helmet: a contact move's blow on the holder (standing or not),
  its user standing and not the holder: the item's banner, the user
  loses 1/6 of its max HP, at least 1, "{pokemon} was hurt by the Rocky
  Helmet!" (19:424-426); not with Magic Guard. At each blow. Item
  Thief reads the same amount (`helmet_damage()`).
- Words `wg.battle.hurt_by_item` (19:1044) and `wg.battle.rocky_helmet`
  (19:424).

**Batch 6fb, as built.** The moves refused, as the reference's:
- A hook `on_move_disabled_check(battle, user, move)` answers the events
  that refuse `move` to `user` (a banner, words), never saying them;
  `move_refusal()` of `battle_field.gd` asks the effects of every battler
  on the field, in their order on the field, nothing drawn (each choice
  menu asks it). `usable_moves()` leaves a refused move out, so the
  menu, the wild AI and Struggle agree: with nothing left, Struggle. The
  player's choice of a refused move says its events and is not taken.
- Choice Band, Choice Specs, Choice Scarf: once the holder used a move
  since it came onto the field (its history's last move but Struggle, a
  move tried counted; one used on the turn it came is not), any other is
  refused: the item's banner, "{pokemon} cannot use {move}!"
  (19:911-913). Assault Vest: the holder's status moves, the same.
  Used anyway (a choice made before the item came, by Trick): "{pokemon}
  used {move}!", "But it failed!" (`on_move_prevention_user`), no PP.
- Disable's effect (`effects/disable.gd`): on its holder, the move
  refused 4 turns (counted at the end of each), "{pokemon}'s {move} is
  disabled!" (19:595-597) when chosen or used anyway (a rampage stops);
  as it ends, "{pokemon}'s move is no longer disabled!" (19:598-600); gone
  as the holder leaves. The move Disable: later.
- Cursed Body: a move of another that hit the holder (any move, as the
  games: the reference asks for contact), the holder standing, its user
  standing, not Struggle, the user without a move disabled (the
  reference reads the holder's), 3 times in 10: its banner, that move
  disabled, "{pokemon}'s {move} was disabled!" (19:592-594). Nothing
  drawn otherwise.
- Words `wg.battle.cannot_use` (19:911), `wg.battle.disabled` (19:592),
  `wg.battle.is_disabled` (19:595), `wg.battle.disable_ended` (19:598).

**Batch 6fc, as built.** The items of the turn:
- A hook `on_speed_bypass_check(battle, user, move)`: the events that
  let `user`'s move go first in its priority this turn; the battler's
  effects asked as the turn's actions are made (`first_in_priority()` of
  `battle_field.gd`). Sorted after the priority, before the Speed; the
  events said just before its action.
- Quick Claw: 2 times in 10, drawn for its holder only (no draw without
  one): "{pokemon}'s {item} let it move first!" (19:1031-1033), no
  banner. The reference draws for one battler at most, never the first
  in order, and says it as the turn starts.
- A hook `on_pre_drain(battle, user, target, move)` of both's effects,
  nothing drawn: their product times the HP drained, rounded down after,
  as the reference's. Big Root: × 1.3 to its holder's moves.
- After each entry onto the field, as after each action, every effect
  on the field is told (`on_post_action_event`, at the end of `enter()`
  of `battle_field.gd`).
- White Herb: then, the holder standing on the field with a stage below
  0 (an Intimidate as it enters, faster or slower; a Growl): the item's
  banner, "{pokemon} returned its status to normal using its {item}!"
  (19:1016-1018), every lowered stage at 0 (the raised ones kept), the
  herb used up.
- Persim Berry (`items/cure_berry.gd`): as the holder, standing, is given
  a status its berry cures (its data's `statuses`: confusion), the berry
  used up, then its use, Pluck's (`eat()` of `battle_items.gd`: the bag's
  `heal` use, `item_rules.gd` untouched): "{pokemon} snapped out of its
  confusion." (19:351-353). No banner, as the reference's.
- A Mega Stone: `can_lose()` keeps on its holder the item one of its
  form's evolutions asks by its `mega` condition, as the reference's
  `holds_own_megastone?`; no list of species.
- Words `wg.battle.quick_claw` (19:1031) and `wg.battle.white_herb`
  (19:1016).

**Batch 6g, as built.** What was left of step 6's abilities:
- Illuminate: already there with feature 31 (the encounters' steps ×
  0.5, `encounters_config.gd`); nothing in battle, as the reference's.
- Honey Gather (`gather_honey()` of `battle_items.gd`, from `_finish()`):
  as a battle ends but in a defeat (won, fled, caught, blown away), each
  of the player's Pokémon whose own ability (its Pokémon's) is Honey
  Gather, holding nothing after the battle (`kept_item`), draws: below
  half its level in 100, it keeps Honey (`honey`). An egg draws but
  finds none, as the reference's; no draw otherwise. No words.
- Studio's French plural branch of a held item's words (Quick Claw's,
  White Herb's) said for one item, their `.wild` and `.foe` lines too
  (`LABEL_SINGULAR` of `studio.gd`).

### Step 6's choices

These follow the main games where the reference is wrong (*Where the
reference is wrong*). Numbers follow the reference (decision 1).
- A speed tie in `each_effects` and at the start's switch-in is drawn,
  as the main games and as the actions; the reference's sort sets no
  order.
- Weather, incenses and plates read the move's final type. The reference
  reads its data's type.
- Schooling says Studio's lines (59:1864 to 1871, by side). The
  reference asks 18:288 and 18:289, absent from the sample. Its Aurora
  Veil and its snow ask those two lines too.
- A sandstorm and hail say each Pokémon hurt (19:396 to 401, Studio's
  lines the reference doesn't use).
- The map's weather stays after the battle.
- Blaze, Overgrow, Torrent and Swarm act at 1/3 of the max HP or less.
  The reference compares with 0.333.
- Dry Skin healed by a Water move keeps no target: the move does nothing
  more.
- Water Absorb and Volt Absorb under Heal Block take the move and heal
  nothing. The reference lets the move hit.
- Oblivious blocks infatuation, Taunt and Intimidate, not Encore.
- Keen Eye's test of Mold Breaker reads the attacker, not the holder.
- Clear Body and Leaf Guard guard against an effect with no launcher
  (Sticky Web, Toxic Spikes).
- Mold Breaker ignores Damp and Grass Pelt too.
- Immunity, Insomnia and Vital Spirit keep their statuses off with no
  launcher too (Toxic Spikes); the reference lets one through, then
  cures it as the holder enters.
- Corrosion doesn't poison a Pokémon that has another status. The
  reference replaces that status.
- Stakeout doubles on any target that came out this turn. The reference:
  only one switched in by choice.
- Technician reads the move's own power on its target; the reference, its
  data's (0 for Low Kick, always boosted).
- Water Bubble halves the Fire moves on its holder; the reference halves
  its defense, doubling them.
- Sheer Force boosts only the holder's moves, and takes off only that
  move's effect; confusion is an added effect too. The reference boosts
  the moves on the holder too, and keeps every added effect off for the
  whole battle once one move was boosted.
- Flash Fire keeps off only Fire moves, before their accuracy; the
  reference, after it, and keeps off every burn.
- Contrary turns a change before its bounds and preventions: lowered at
  -6, it rises; Mist and Clear Body don't keep a turned drop off. The
  reference tests them on the change as asked.
- Magic Guard also keeps off recoil, Jump Kick's crash and Spiky Shield,
  as the main games; the reference doesn't.
- Arena Trap keeps the player from running away, with Wrap's words. The
  reference lets them run, and never says its line (19:881).
- Bulletproof and Soundproof, as every immunity, come before the
  accuracy's draw. The reference draws it first.
- Sheer Force is cleared after each move. The reference never clears it.
- A gem shows nothing and stays on a miss or a status move. The
  reference shows its banner.
- Rocky Helmet says its line (19:424) and spares Magic Guard.
- White Herb acts after an action, and after the entries too
  (Intimidate's drop). The reference waits for the end of an action.
- Big Root strengthens Leech Seed's drain.
- Life Orb's recoil comes after hitting a Substitute too.
- A Choice item's lock reads the last move other than Struggle. The
  reference can crash on a Struggle-only history.
- Quick Claw can act for every battler (step 1's choice).

## Step 7 — trainers

A trainer sees the player, walks up, speaks, and fights with its own
Pokémon, its own bag and its own mind; the player wins money, or loses
it. Step 7 is the engine's: a game made in Godot alone gets its
trainers. Studio's trainers are imported at step 10, with the words of
its scripts (`start_trainer_battle`, `trainer_eye_sequence`); until then
the sample gets the battle's words, and its `play` judge fights a
trainer it declares itself.

Doubles (two trainers, an ally, a lone trainer fighting double) are step
8; Mega Evolution by the AI and battle scripts, step 11.

Four batches, one PR each, in this order:

| # | Batch | What |
|---|---|---|
| 7a | **The trainer and its battle** | `WgTrainer`, read at start; `start_trainer()`; its words as it starts, sends a Pokémon out, ends; the money won and lost |
| 7b | **The AI** | the seven levels as the reference's: the moves weighed, a switch, an item from the trainer's bag, who comes after a faint; the wild AI is level 0 |
| 7c | **The screen and the event** | the trainer on the screen (in, out, back at the end), its musics, the "switch?" question and the `battle_style` option; the `trainer_battle` event command |
| 7d | **Sight and walking up** | the sight's walls (two remontées), the `trainer_sight` command: the "!", the eye music, the walk that stops when blocked, the line |

### Batch 7a: the trainer and its battle

**`WgTrainer`, a resource a game declares** (`battle/trainer.gd`), in the
paths' `trainers` folder (`<id>.tres`), read at start with the other
data (`Wildgrass.data`): fourteen small files in the sample, so a battle
reads nothing as it starts.

| Field | What | The reference's (Studio's) |
|---|---|---|
| `id` | its id | `dbSymbol` |
| `title` | its class, a key or words (`"Youngster"`) | `classSymbol`'s class, file 78 |
| `name` | its name, a key or words | file 62 |
| `party` | its Pokémon, rows of the maker's options: `species`, `level` (or `min_level` and `max_level`, drawn), `form`, `shiny` or `shiny_rate`, `gender`, `nature`, `ability`, `held_item`, `moves`, `ivs`, `evs`, `friendship`, `nickname`, `ball` | `party` |
| `bag` | the items its AI may use, `{item: amount}` (7b) | `bagEntries` |
| `ai` | its AI's level, 0 to 7 (7b) | `ai` |
| `money` | the base of the money won: × the level | `baseMoney` |
| `won_text`, `lost_text` | what it says once the player won, once the player lost; a key or words; empty: nothing | files 48 and 47 |
| `picture` | its picture in battle (7c) | `resources.sprite` |
| `music`, `won_music`, `lost_music`, `eye_music` | its battle's music, once the player won, once the player lost, as it spots the player (7c, 7d); empty: the `audio` config's | `resources.musics` |

- The texts are from the player's side, as `battle.result`: `won_text` is
  the reference's `defeat_text`.
- The catalog: `Wildgrass.battles.trainers` (`find(id)`, `register()`,
  `add_source()`, `ids()`), as the species'. A source is how step 10
  gives Studio's.
- `battles.gd` is the service's face: `start_trainer()` is its 21st
  public method (the lint's limit lifted with its reason, as the
  party's). The trainers' catalog is its own small object, and the
  service's player (`battles.trainer`, the `WgTrainerService`) is
  renamed `battles.player`, so `trainer` and `trainers` are not side by
  side.
- `double` (a lone trainer fighting two at a time) comes with step 8.

**Starting.** `await Wildgrass.battles.start_trainer(id, options)`, its
result (`won`, `lost`; `&""` if it could not be played):
- `options`: `can_lose` (false); 7c adds `music`.
- The trainer's Pokémon are made fresh each battle by the maker, as the
  reference's (`to_creature` at each battle): a level range draws again,
  a shiny rate draws again. Its bag is copied (7b): what it uses comes
  back next time.
- No battle against an unknown trainer, one with no Pokémon, or with no
  Pokémon able to fight in the party: logged, `&""`, the event goes on.
- Running away is refused (step 1), a ball is blocked (step 4), the
  experience is × 1.5 (step 3).
- `WgBattleSetup.trainers` holds the foe's trainer (one until step 8);
  `kind` is `trainer`. A setup with no trainer (a test, a script's own
  battle) says a wild Pokémon's words and uses the AI of level 0.

**The start, in the logic** (the screen plays them, 7c):
1. "You are challenged by {title} {name}!" (18:8,
   `wg.battle.trainer.challenge`).
2. "{title} {name} sent out {pokemon}!" (18:15,
   `wg.battle.trainer.sent_out`).
3. The player's "Go! {pokemon}!" as now.

**A fainted foe's replacement**, at the end of the turn as now, says
"{title} {name} sent out {pokemon}!" too: the class is kept, as the main
games' (the reference says the name alone after the start, 18:18).

**The end.**
- **Won**: "You defeated {title} {name}!" (18:46), the trainer's
  `won_text`, then "{player} received ${money} for winning!" (18:60),
  unless the money is 0.
- **The money won**, as the reference's: the trainer's `money` × the
  level of its Pokémon last on the field, × 2 if one of the player's
  Pokémon that met a foe holds one of the `battle` config's
  `prize_items` (`amulet_coin`, `luck_incense`). It goes to the bag (at
  most the `bag` config's `max_money`; the reference has no limit).
  Happy Hour and Pay Day add theirs when their procedures come.
- **Lost**: the trainer's `lost_text`, then step 3's lines, "{player}
  gave ${money} to the winner..." (18:58) in place of "panicked and
  dropped" (18:57); the money lost as step 3's.
- **Lost, `can_lose`**: the trainer's `lost_text`; no money lost, no
  lines, nobody sent back, as the reference's.
- A trainer beaten is no quest's objective by itself: the reference's
  `beat_npc` is written by a script, the engine's
  `Wildgrass.quests.record(&"beat_npc", …)`.

### Batch 7b: the AI

**The levels, as the reference's** (`200 GenericAI.rb`): what each sees
and may do. The `battle` config's `ai_levels` holds them, so a game
changes them.

| Level | Sees or may | The reference's trainers |
|---|---|---|
| 0 | nothing: a move at random | wild |
| 1 | the power | youngster |
| 2 | + the effectiveness | bird keeper |
| 3 | + the move's kind (its own weighing) | sailor |
| 4 | + Mega Evolution (step 11), switching, items (boosts) | gambler |
| 5 | + choosing the target (doubles, step 8) | boss |
| 6 | + healing (an item at `ai_heal_threshold` of its HP or less, 10 %) | gym leader |
| 7 | + reading the moves the player's Pokémon used (to switch) | champion |

**A choice, as the reference's** (`100 Base.rb`, `101 MoveActionFor.rb`):
- **The moves it can use**: PP left, not refused (Disable, a Choice
  item), the forced one if any; a trainer's move whose procedure the
  engine lacks is not one (the reference never picks a move without its
  own class). A wild Pokémon keeps them, its draw as before: 207 of the
  sample's 728 moves have no procedure yet. None: Struggle.
- **Each move weighed** on its target (its user for a move on its own
  side: Recover, Reflect, Heal Bell), a product, 1 to start:
  - the power (level 1+): `0.75 + 0.125 × (1 + erf((power ×
    effectiveness − mean) / std))`, the reference's curve fitted once on
    the game's damaging moves (mean: their median × 1.5; std: √2 × the
    larger of 20 and 1.5 × their 10th to 90th percentiles' gap ÷
    2.5631), 0 if immune. A status move: `exp((sent − turn + 1) / 10) ×
    effectiveness × 0.85`, less each turn since it came out; at level 3+
    a procedure with its own weighing gives the effectiveness alone;
  - the effectiveness (level 2+, inside the power): STAB × the type
    factor; a status move 1, or 0 if immune; below level 2, 1;
  - its kind (level 3+, or a weighing that asks): `sqrt(attack /
    defense)` by default (Sp. Atk / Sp. Def for a special move), the raw
    stats; a status move 1; a procedure's own weighing (below);
  - a status move whose statuses can no longer work (the target has one
    already, is confused already): drawn from 0.15 to 0.5.
- **The best is chosen**, a tie drawn. When every weight is equal (the
  wild AI), the draw is the one the wild AI makes now, one `randi_range`
  over the usable moves: the seeded battles keep their draws (one move
  alone takes no draw, as before). A wild Pokémon's status move
  that can no longer work weighs less too (every level does so).
- **The procedures' own weighing**, the reference's, for those the
  engine has (`battle/ai_weighing.gd`), each from a level: `heal` and
  `heal_weather` (1: `(1 − HP share) × 2`), `heal_bell` (1: 0.75 to 1
  when one is cured), `reflect` (1: low if its wall is up), `weather`
  and `terrain` (1: low if already on; × 1.1 with the item that
  lengthens it, level 3), `multi_hit` and `2hits` (3: the power of every
  blow), `cantflee` and `foresight` (1: low if already on). A game adds
  its own: `Wildgrass.battles.register_ai_weighing(procedure, weighing,
  level)`, `weighing` a dictionary: `weigh` (`func(battle, move, user,
  target) -> float`, in place of the kind's), `effectiveness` and
  `power` (false when `weigh` counts them itself), `always` (true when
  it counts below level 3). The highest level not above the AI's is
  used; another of the same level is replaced, an empty one removes it.

**Switching** (level 4+, `103 Switch.rb`):
- the danger: the best weight of the player's moves seen used on it
  (level 7; else a draw from 0 to 1);
- if its own best move weighs more than the danger, it stays; else each
  bench Pokémon is a choice weighing its best damaging move on the
  player's, among its moves;
- not just after coming out: with a chance `1 / floor(10 / turns^1.2)`
  (one in 10, 4, 2 the first three turns, then always, with no draw); always allowed when every move weighs 0;
- not when held (Wrap, Mean Look), as the player.
- Words: "{title} {name} withdrew {pokemon}!" (18:31), then "sent out"
  (7a).

**Items** (level 4+, `104 Item.rb`), from the trainer's bag (a copy):
- a boost (X Attack…, Dire Hit, Guard Spec.) that can work, weighed
  `exp((sent − turn + 1) / 10) × 0.85`;
- level 6+: a heal at `ai_heal_threshold` of its HP or less (the
  reference's list), weighed `HP given / max HP × 2` (a share item: its
  share × 2); a cure for its status (0.78 paralysis, 0.85 freeze, 0.76
  sleep, `1 − HP share / 4` poison and burn);
- among its moves' weights; used in the items' place of the turn, with
  step 4's uses on its battler (`item_use_of`), after "{name} used
  {item}." (the player's `wg.battle.item.used`, 18:34, with the
  trainer's name: the reference's line with the class, 18:36, lacks a
  space in English). One that does nothing is not given back.
- The item leaves its bag once chosen, as the reference's.
- The `battle` config's `ai_boost_items`, `ai_heal_items` and
  `ai_cure_items` hold the reference's lists.

**Who comes after a faint** (`request_switch`): the bench Pokémon whose
best damaging move weighs most on the player's Pokémon, a tie drawn;
every level does so, as the reference's. A trainer's Pokémon leaving in
the middle of a turn (U-turn, Baton Pass) is replaced the same way, with
its words: step 5f's "says nothing yet" is done.

### Batch 7c: the screen and the event

**The screen** (the engine's look; Studio's, step 9):
- The trainer's `picture` stands where its Pokémon will; "You are
  challenged by…" said, it leaves and its Pokémon comes out with "sent
  out", as the reference's (its transition's slide is step 9's).
- The party balls of both sides (each Pokémon: none, fainted, a status,
  fine), shown while the player chooses, as the reference's.
- Won: the trainer comes back, then its words and the money line.
  Lost: it comes back, then its `lost_text`.
- The logic says when the picture moves: a `trainer` event (`what`:
  `in` before the challenge, `out` after it, `back` before the last
  words, won or lost); the screen slides it (`battle_screen_trainer.gd`,
  the `trainer_picture` node). A trainer with no `picture`: nothing moves.
  The balls: red fine, orange with a status, grey fainted, dim none (an
  empty place, an egg), six a side, the engine's look.

**Musics** (the `audio` config's new roles, Studio's sound design by the
Studio layer):
- the battle: `start_trainer`'s `music`, else the trainer's, else
  `trainer_battle` (`baseTrainerBattle`);
- won: the trainer's `won_music`, else `trainer_victory`
  (`baseTrainerDefeatBattle`); the reference plays the wild one there
  (remontée);
- lost: the trainer's `lost_music`; none: the battle's goes on, as the
  reference's.

**"Switch?"** (18:21): when the trainer's Pokémon fainted at the end of
a turn, the battle single, the player's Pokémon alive with another able
one, "{title} {name} is about to send in {pokemon}. Will you switch
your Pokémon?", yes or no (yes first); yes opens the party, which may be
cancelled. The player's switch comes first. The `battle_style` option
(feature 10: "Switch", "Set"; Studio's words 42:12 to 15) turns it off;
on by default, as the reference's.
- In the logic: the trainer's next Pokémon is chosen once (its AI) and
  kept in `battle.offered`; `needs()` says `{kind: offer, battler}`, no
  turn is played meanwhile, and `replace(index)` answers (-1: no). A
  Pokémon that cannot come answers nothing, the question asked again.
  The player's Pokémon knocked out in the same turn: no question, the
  trainer's comes, then the player's replacement.
- `battles.offers_switch` (the option) goes to the setup's
  `offers_switch`; a setup made by hand asks by default.

**`WgEventTrainerBattle`** (`trainer_battle`), the reference's
`start_trainer_battle`: `trainer` (an id), `can_lose` (false), `music`
(none), `disable` (the local switch turned off once a battle was
played, `A`: the reference turns it off as it starts, the same for the
player), `enable` (the one turned on when won, `B`); empty: none;
neither changes when no battle was played. The event waits
for the battle and stops after a defeat that sends the player back
(step 3), as a wild battle's (one `meet()` of the run for both: a
`trainer` in its rules, the trainer's; else the wild one pending). The
command sets its switches from a static function, the flags named
before the battle: the defeat that ends the list lets go of its
commands and may free the event's map.
- So a trainer beaten for good shows its page `B`; a trainer that won
  is back at its first page, sees the player again, and fights again,
  as the reference's.

### Batch 7d: sight and walking up

**The sight** (`event_sight.gd`, feature 21's `sees_player`), the
reference's rule kept where it is right:
- the player within `reach` cells ahead, on the watcher's level; the
  action key pressed facing it, as now;
- **on a line**: going ahead, nothing stops the sight before the player;
- **in a band** (`side` > 0): the same on the player's own line, and the
  way across to that line clear. The reference sees through walls in a
  band (`player_spotted_rect?` replaces the cell blocked by the
  player's): a wall in the way now stops it.
- **The watcher's "through" flag does not count**: walls and characters
  stop the sight. The reference's through event never sees on a line
  (its way is never blocked), and always sees in a band.
- **No Pokémon able to fight**: nothing is seen. The reference sees the
  player, starts no battle, and its trainer sees the player again and
  again.

**`WgEventTrainerSight`** (`trainer_sight`), the reference's
`trainer_eye_sequence`:
1. The event turns to the player.
2. Unless it already stands next to the player (the player spoke to it):
   the `exclamation` sound (Studio's `defaultExclamation`) and the
   `exclamation` emotion over it (feature 18's particles), 54 frames, as
   the reference's.
3. The eye music: the command's `music`, else its `trainer`'s
   `eye_music`, else the `audio` config's `trainer_eye` (Studio's
   `defaultEye`); it plays over the map's, which comes back after the
   battle. None: the map's goes on.
4. It walks toward the player, a step at a time, the longer way first,
   the other when blocked, until next to the player. **Blocked both
   ways, it stops where it is** and the sequence goes on; the
   reference's loop never ends and the game freezes.
5. Both face each other; its `text` is said (a key or words).

The player can't move meanwhile (an autorun page, as the reference's).

Done (7d): `event_sight.gd`'s `sees_player` walks the way across to the
player's line, then ahead on it, every step clear but the last (into the
player's cell); the reach, the level and the action key as before.
`PLAYER_SEEN` sees a player with no Pokémon able to fight, as the
reference's: the same sight stops a player that has none (the sample's
blocking girl, `player_spotted?(3) && $actors.empty?`). A trainer still
does not see it, as planned above: its `PLAYER_SEEN` sets
`able_to_fight` (the sight's `able_to_fight`, the scripts'
`sees_player(reach, side, watcher, able_to_fight)`), one option rather
than a hand-written script term on every trainer. A trainer's event is
three pages (wiki: Add a trainer): parallel, `PLAYER_SEEN` with
`able_to_fight` turning `A` on; `local:A` autorun, the sight and the
battle; `local:B`, its talk. The reference does `A` off at the battle's
start and sees the player again and again when no battle can start; we
never turn `A` on then, because a page turning it off would only be
seen again the next frame: so no endless sight, and the trainer sees
the player once a Pokémon can fight. Studio's words do the same:
`player_spotted` sees any player, `trainer_spotted` and
`trainer_spotted_rect` (the reference's aliases) pass `able_to_fight`.
The party is read after the reach and the level, before the way is
walked. The command
runs its parts as a child list (turn, surprise, `WgEventWait`, eye
music, walk, face, `WgEventSay`); the walk and the turns wait for the
characters each frame. The eye music: `WgAudioService.play_over(role,
name)`, the music under it kept by `memorize()` until another music is
asked, so the battle's `restore()` brings the map's back. The `audio`
config's `trainer_eye` (music) and `exclamation` (effect); Studio's
`defaultEye` and `defaultExclamation`.

### Step 7's choices

Seen by the player, sent to Ludovic (08/12):
1. A wall stops a trainer's sight in a band, as on a line (the reference
   sees through it); a "through" trainer sees as any other (the
   reference's never sees ahead and always sees in a band).
2. A trainer blocked as it walks up stops and speaks there; the
   reference's game freezes.
3. The trainer's class is said each time ("Youngster Joey sent out…",
   "withdrew…"), as the main games; the reference says it at the start
   only. Its item's line names it alone (Studio's line with the class is
   broken in English).
4. The victory music against a trainer is the trainer's
   (`baseTrainerDefeatBattle`); the reference plays the wild one.
5. The AI levels as the reference's: level 1 trainers (most of the
   route's) use no item and never switch; their bags (Lucie's Super
   Potion, Robin's Full Heal) stay full.
6. The wild AI is level 0 as before; it never picks a move the engine
   can't do.
7. The money won is limited by the bag's `max_money`, as the main games.
8. "Switch?" on by default, with its `battle_style` option.

Chosen (Ludovic, 08/12): every proposal above.

### Tests

- 7a: a trainer found, registered, read from its folder and from a
  source; its party made fresh (a range drawn again); no battle with an
  unknown trainer, no Pokémon, no able Pokémon; the words in order (start,
  replacement, won, lost, `can_lose`); the money (× level, × 2 by each
  prize item, only when its holder met a foe, 0 says nothing, the bag's
  limit); a setup of kind `trainer` with no trainer says a wild one's
  words; the Studio layer's lines (French in the singular); mutations.
- 7b: each level's weighing against hand-computed values (the curve on a
  small move list, each factor alone), the tie drawn and the wild AI's
  draw kept, each procedure's weighing, switching (danger, the chance by
  turns, held), items (boost, heal under the threshold, cure, the bag's
  copy), `request_switch`; mutations.
- 7c: the screen's order of words and pictures, the musics, the question
  (yes, no, cancelled, its conditions), the option; the event command
  (switches A and B, `can_lose`, stopping after a defeat).
- 7d: sight on a line and in a band with walls and characters, through,
  the walk (straight, around, blocked), the sound, the emotion, the
  music, the line.
- The sample: the `play` judge fights a trainer it registers.

## Decisions for Ludovic

1. **Which numbers by default?** The reference mixes older games' numbers.
   The main games today:
   - paralysis: speed ÷2 and 1 in 4 (the reference: speed ÷4);
   - burn: 1/16 a turn (the reference: 1/8);
   - critical hits: 1 in 24 at stage 1 (the reference: 1 in 16);
   - confusion: 1 in 3 (the reference: 1 in 2);
   - sleep: 1 to 3 turns (the reference: 1 to 4);
   - multi-hit: 2 and 3 hits 35 % each, 4 and 5 hits 15 % each (the
     reference: 37.5 % and 12.5 %).

   Chosen (Ludovic, 04/12): the reference's numbers by default, all in
   the `battle` config, so Mirage or another game can take the main
   games' numbers.
2. **Move animations:** none at first (the reference's option "battle
   animations off" plays a complete battle). Most of the reference's come
   from RPG Maker's animation files: playing them is a feature of its own,
   after these steps.
3. **How deep before trainers:** this plan puts the common procedures (5)
   and the abilities and items (6) before trainers (7). Trainers could come
   right after step 4, with fewer working moves.

4. **Losing before step 3.** Step 3 brings the trip back to the centre
   (money lost, the return point, common event 3). Until then a lost
   battle needs an end. Proposed: "{player} has no more Pokémon that can
   fight!" and "{player} blacked out!", then the party is healed and the
   player stays where they stood. Else the battle could refuse to start
   with no able Pokémon, and a lost battle leave the party fainted.

   Chosen (Ludovic, 04/12): healed where they stood, until step 3.
5. **The engine's layout.** At the reference's places, the message box
   (y 188–240) covers the player's bar (y 198) and its menu, so the
   reference hides the bar while the player chooses (its HP only with the
   Y key) and says nothing ("What will {pokemon} do?" is commented out).
   Proposed for the engine's look: the main games' single screen, the
   player's bar above the box at the right, the box split with the menu
   during the choice, the line said. Step 9 brings the reference's places
   with Studio's pictures either way. Else: the reference's places now.

   Chosen (Ludovic, 04/12): the main games' single screen.
6. **Common event 3 in the sample.** The plan puts the return point and
   common event 3 at step 10. Without them, the sample's player wakes up
   at the centre with a fainted party, and its nurse does not heal either.
   - Proposed: step 3 brings what both events need:
     - Studio's `event_calling` condition;
     - the 355 blocks that heal (`heal_party`, the follower's update);
     - the player's "giving" and "taking" states (its picture as the
       nurse takes the balls).
     The Nuzlocke branch (the PC) stays at step 10.
   - Else: step 3 stops at the engine, and the sample heals at the centre
     only from step 10.

   Chosen (Ludovic, 04/12): in step 3; the Nuzlocke branch at step 10.
7. **The engine's look for experience.** Proposed: a line for each Pokémon
   that gained, as the main games before the sixth generation (with the
   reference's rule, the whole party gains each time). The gauge fills in
   the player's bar. Else: the main games today, a line for those that
   fought and one line for the rest, even without the Exp. Share.

   Chosen (Ludovic, 04/12): a line for each Pokémon.
8. **Badges for the money lost.** The engine has no badges yet (gyms come
   with trainers), and Studio keeps them in its trainer, not in a variable.
   Proposed: a `badges_variable` in the `battle` config, empty by default
   (0 badges: `8 × level`), until badges come. Else: wait for badges and
   lose `8 × level` until then.

   Chosen (Ludovic, 04/12): `badges_variable`, empty by default.
9. **The bag in battle and catching.** Step 4's choices are in its own
   table: the welcome's order, the nickname question, a blocked ball, the
   Dream Ball, the items with no effect, Dire Hit and Guard Spec, the
   boxes, the last item used, the branch after a catch.

   Chosen (Ludovic, 06/12): every proposal of the table.
10. **Aurora Veil has no words in Studio.** Its lines are missing from
    the sample's file 18 (287 reads `[~ 287]`, 288 and 289 are absent):
    the reference shows an error in their place. The engine keeps Aurora
    Veil failing, even in hail. Proposed: the engine gets its keys
    (raised and ended, by side) with the main games' words, and the
    sample gives its own English and French lines, as for `wg.battle.pp`
    which Studio doesn't have either. Else: it keeps failing until
    Studio has its lines.

    Chosen (Ludovic, 07/12): the engine gets its keys,
    `wg.battle.aurora_veil` and `.ended`, each with its `.foe`, in the
    main games' words; the Sample gives its English and French lines. In
    hail felt, for 5 turns (8 with a Light Clay), physical and special
    damage on its side halved, as the walls'; broken by Brick Break and
    Psychic Fangs; not added to Reflect nor Light Screen. Built in 6b.

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| Some actions compare inconsistently (a triple battle's shift against an item, Focus Punch against everything, a wild Pokémon running against a switch): such a turn has no defined order. | One order: switches, items, Mega Evolution, then moves by priority and speed. |
| A speed tie is left to the sort. | Drawn, as the main games. |
| Quick Claw and its kind never work for the first action of a priority group. | Every battler can get it. |
| Accuracy is tested before immunity: "missed" against an immune Pokémon. | Immunity first: "It doesn't affect…". |
| Accuracy and evasion multiply apart (+1 and +2: 0.8). | One stage, bounded: 0.75, as the main games. |
| The end of turn goes by kind of effect, not effect by effect. | The same (its order is kept; no game depends on the other). |
| Confusion's damage has no `+2` and no random factor. | The formula of any move: `+2`, 85–100 %. |
| A Pokémon of Ice type can be frozen by a move not of Ice type (Tri Attack). | Ice types never freeze. |
| A frozen Pokémon hit by a Fire move stays frozen. | It thaws, as the main games (step 5, with the hooks after damage). |
| A critical capture catches at once. | One shake test, as the main games (step 4). |
| The Dive Ball counts its bonus twice on water (×12.25): Studio's data and its rule both say 3.5. | Once, ×3.5: the Studio layer gives it `catch_rate` 1 (step 4). |
| The Master Ball goes through the formula: against an Ultra Beast (×0.1) with a low catch rate, it can fail. | It always catches (step 4). |
| A wild Pokémon that cannot be caught (catch rate 0, the no-catch switch) gets "The Trainer blocked your Poké Ball!". | The same line for now (Studio has no other); a game gives its own words to `wg.battle.ball.blocked`. |
| The Beast Ball's ×5 against Ultra Beasts never applies: its test compares the ball object with a name, so every ball gets ×0.1. | It applies (step 4). |
| The Moon Ball reads the species' first form: a form that evolves by a Moon Stone while the first does not gets no bonus, and the other way round. | The Pokémon's own form (step 4). |
| A new box's name replaces an ASCII `2` in "Box 2": in Japanese ("ボックス２") every new box is named "Box 2" again. | The last digit, ASCII or fullwidth, is the number (step 4). |
| Battle-usable items with no battle effect (`x_attack_2`, `red_flute`…) are used up for nothing. | Refused and kept (step 4, decision 9). |
| The money lost goes by the level of the Pokémon last on the field. | By the highest level, as the main games (step 3). |
| After a defeat sending the player away, the event list that started the battle goes on, its event forgotten. | It stops (step 3), a parallel one too. |
| A wild battle a script starts plays no start sound; one the map starts plays it. | Every battle plays the `battle_start` sound. |
| `each_effects` and the start's switch-in leave a speed tie to an unstable sort. | Drawn, as the actions' (step 6). |
| The weather in battle forgets the map's after the battle: the next battles have none. | The map keeps its weather (step 6). |
| Rain, sun and incenses read the move's data type, not its final type. | The final type (step 6). |
| Schooling, Aurora Veil and snow ask lines 18:288 and 18:289, which Studio doesn't have (and they can't all be right). | Schooling says Studio's 59:1864 to 1871 (step 6). |
| Blaze and its kind compare the HP share with 0.333. | 1/3 exactly (step 6). |
| Sheer Force stays on after its first move. | Cleared after each move (step 6). |
| A gem shows its banner on a miss or a status move without being used. | Nothing then (step 6). |
| The send-out and recall phrases are drawn by HP modulo 5 or 2; two of them never show. | Chosen by the foe's HP, as the main games (step 2). |
| The battle bar's EXP gauge fills only 58 of its 88 pixels. | All of it (step 9). |
| A move with no PP buzzes with no word. | "There's no PP left for this move!", its unused line (step 2). |
| An unknown move procedure does nothing, silently, and the AI never picks it. | Logged once; it hits as `basic`, or fails. |
| A trainer walking up to the player, blocked, freezes the game. | It stops where it is blocked (step 7). |
| A trainer's sight band (`player_spotted_rect?`) sees through walls. | Walls block it (step 7). |
| A trainer whose event goes through never sees the player ahead, and always sees in a band. | Its "through" flag does not count for its sight (step 7). |
| The victory music against a trainer is the wild one's: the system's battle end music falls back to it before the trainers' is read. | The trainer's, else `trainer_victory` (step 7). |
| A trainer's class is said at the start only; its replacement, its recall and its item name it alone, though Studio has the lines with the class. | The class each time, as the main games; its item's line alone, Studio's with the class lacking a space in English (step 7). |
| A multi-hit move says its effectiveness only at the planned last blow: a target fainted before it hears none. | Said at the last blow landed (step 5). |
| "Hit 3 time!": the English plural of the hits' count is read from a value left by the battle's start. | The plural from the count (step 5). |
| A fainted target's words come before "A critical hit!" and the effectiveness. | The blow's words, then the faint (step 5). |
| "It's a one-hit KO!" comes after the faint. | Before it (step 5). |
| Explosion's user survives when it misses or when no target is reached for another reason than immunity. | It faints whenever it reaches no target, unless none is left (step 5). |
| Psyshock is a physical move for the whole engine: a burn halves it, Reflect reduces it. | A special move hitting the Defense (step 5). |
| A two-turn move, a recharge or a rampage whose user falls asleep or flinches is counted on through it, by a rule that does the opposite of its name: Hyper Beam can recharge for several turns. | Stopped, it ends (step 5b). |
| Freeze Shock's charge reads a line about PP; Solar Blade says nothing. | Freeze Shock's own line (19:866); Solar Blade says Solar Beam's (step 5b). |
| Brick Break breaks the walls after its blow, and says each end twice. | Before its blow, each end once (step 5d). |
| Aurora Veil's end says Safeguard's line; its other lines are missing from Studio's file 18, an error shown in their place. | The engine's own keys in the main games' words, the game's lines for them (decision 10, step 6b). |
| Aurora Veil adds up with Reflect and Light Screen: a physical move under both is quartered. | They don't add up, as the main games' (step 6b). |
| A Pokémon trapped (Wrap, Mean Look) that tries to run away loses its turn, with no word that it failed. | It can't, says so, and the player chooses again (step 5c). |
| Wrap and its kind say their binding words again at each end of turn; their "is hurt by" line is never read. | The binding words once; "is hurt by" at each end of turn (step 5c). |
| Spiky Shield takes 1/8 of the attacker's HP left. | 1/8 of its max HP, as the main games (step 5c). |
| Foresight keeps the target's evasion raised. | Left out, as the main games (step 5c). |
| A Ghost held by Mean Look can't switch out. | A Ghost is never held, as the main games (step 5c). |
| A move on several targets draws its added effect once for all, and Tri Attack's status once: both foes burnt, or neither. | Each target has its own draws, as the main games (step 5c). |
| Recover at full HP counts as a success in its user's history. | A failure, "{pokemon}'s HP is full!" said (step 5d). |
| Refresh cures any status, sleep and freeze too. | Poison, burn and paralysis, as the main games (step 5d). |
| The same terrain again says nothing and counts as a success. | "But it failed!", as the weather (step 5e). |
| Clear Smog, given `haze` by Studio's data, deals no damage. | It hits, then takes its target's stages, as the main games (step 5d). |
| Roar and Whirlwind fail on a Pokémon held (Wrap, Mean Look), with no words; a wild Pokémon roared away ends the battle as the player's fleeing; "{pokemon} was dragged out!" is never said. | The target leaves even held; `blown_away`; the line said (step 5f). |
| Thief's line is read by the user's side alone ("Rattata stole the wild Pikachu's…" for a wild Rattata stealing the player's), and a Rough Skin or Iron Barbs target keeps its item even when the user survives. | The line by the two Pokémon's sides; Rough Skin and Iron Barbs only when the user falls, with step 6 (step 5f). |
| Trick swaps when only one side's item can change hands (a Choice Scarf for Giratina's Griseous Orb). | It fails when either can't (step 5f). |
| U-turn reads the Red Card on its user, not its target. | The target's, with step 6's items. |
| The AI weighs Reflect (Light Screen) low when every foe has a physical (special) move, the test turned around. | Low when no foe has one (step 7b). |

## Not here

- Triples, hordes, roaming Pokémon, the Safari Zone, contests, Z-moves (the
  sample's 18 do nothing in the reference too), Dynamax.
- Move animations (decision 2).
- The PC's screen (step 4 sends a Pokémon to a box; seeing the boxes is
  the PC's feature).

## Tests

- **Step 1:**
  - damage against hand-computed values (each factor alone, the rounding);
  - critical hits by stage, the stages tables, accuracy;
  - the order of a turn (priority, speed, paralysis, a drawn tie);
  - each status: its turns, its damage, its prevention, its immunities;
  - running away (A > B, the formula, tries);
  - whole battles seeded, from the first event to the result;
  - mutations: a no-op in the damage formula, the order, each status must
    be MISSED by none.
- **Step 4:** see its own Tests: every item kind, the catch rate and its
  rules, the shakes seeded, the boxes.
- **The sample, from step 2:** the `play` judge walks into the route's
  grass and plays a battle to its end (won, fled, lost), headless.
