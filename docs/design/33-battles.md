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
| 7 | **Trainers**: their data, sight and walking up, the trainer AI (its seven levels), switching, their words, money won, a battle that may be lost | the route's trainers |
| 8 | **Doubles**: two against two, targets, an ally, two trainers, two wild Pokémon | the arena's double battles, the two wild double groups |
| 9 | **Studio's battle look**: the sample's pictures and positions, its transitions, its experience screen | the battle looks as in Studio |
| 10 | **Studio's trainers and scripts**: the import, `start_trainer_battle` and its variants, `trainer_eye_sequence`, battles built by a script, `call_battle_wild`, the result switches, the return point and common event 3 | every battle of the sample starts as in Studio |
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
			events = battle.choose(WgBattleChoice.use(0))  # or switch_to(), run()
			events.append_array(battle.play_turn())        # every action, the end of turn
battle.result   # &"won", &"lost", &"fled"; later &"foe_fled", &"caught"
```

- Every call returns its events. Each is a `WgBattleEvent`:
  - `kind`: `message`, `hp`, `faint`, `stat`, `status`, `send_out`,
    `recall` (later `sound`);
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
- `result`: `won`, `lost`, `fled` (later steps: `foe_fled`, `caught`).
- `lost` with `can_lose` false is what step 3 turns into the trip back to
  the centre.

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
| The Dive Ball counts its bonus twice on water (×12.25). | Once, ×3.5 (step 4). |
| The Ultra Ball's ×5 against Ultra Beasts never applies. | It applies (step 4). |
| An enemy giving EVs in several stats can go past 510 in all. | 510 at most (step 3). |
| The money lost goes by the level of the first Pokémon. | By the highest level, as the main games (step 3). |
| The send-out and recall phrases are drawn by HP modulo 5 or 2; two of them never show. | Chosen by the foe's HP, as the main games (step 2). |
| The battle bar's EXP gauge fills only 58 of its 88 pixels. | All of it (step 9). |
| A move with no PP buzzes with no word. | "There's no PP left for this move!", its unused line (step 2). |
| An unknown move procedure does nothing, silently, and the AI never picks it. | Logged once; it hits as `basic`, or fails. |
| A trainer walking up to the player, blocked, freezes the game. | It stops where it is blocked (step 7). |
| A trainer's sight band (`player_spotted_rect?`) sees through walls. | Walls block it (step 7). |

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
- **The sample, from step 2:** the `play` judge walks into the route's
  grass and plays a battle to its end (won, fled, lost), headless.
