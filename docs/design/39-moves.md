# Moves with their own rules

Design 33 built the battles and the procedures its steps needed. The
other moves with a rule of their own come here, batch by batch, each move
in its own pull request. Each batch reads the reference first. What the
reference shows stays exact, and each departure carries its own line
"Why: Better than the reference: …". A behaviour kept although the main
games differ is stated in the spec as it is, with no Why.

Text ids are Studio's (file:line). Each id stands for its three lines,
said of the player's Pokémon (+0), of a wild foe (+1) and of a trainer's
foe (+2).

## The frame

- A procedure takes the name of Studio's move data (its battle method
  without `s_`): `disable`, `leech_seed`, `payday`, `substitute`,
  `heal_block`. Each is one file in `battle/procedures/`, registered in
  `PROCEDURES`. None of the five has one today: the four status moves
  fail, and Pay Day hits as `basic`.
- An effect is one file in `battle/effects/`, as `disable.gd` already
  is.
- The end of the turn already runs in the reference's order: by kind of
  effect, each Pokémon's own effects first, by raw Speed. Leech Seed's
  drain falls in that first band, as the reference's does.
- **Two shared tools come with batch 1. Later batches use them, and no
  second way is added:**
  - **`_BattleHealth.can_heal(battle, battler, blockable := true)`** is
    the only gate of every heal in battle: moves, held items, abilities,
    terrain, Leech Seed, drains, and later Ingrain and the rest. It is
    false at full HP, and under Heal Block unless `blockable` is false.
    The bag's items and Regenerator pass false, as the reference's do.
    - `heal()` asks it, and says 19:890 "{pokemon} was prevented from
      healing due to Heal Block!" when Heal Block refuses.
    - A heal the reference keeps silent asks `can_heal` before calling
      `heal()`, and says nothing.
  - **The substitute's test** says whether a move reaches a target
    behind its doll. It does not when all three hold:
    - the target has the doll;
    - the user is not the target;
    - the move lacks the `bypasses_substitute` flag (Studio's
      `isAuthentic`).
    There is no separate sound test, as in the reference.

## Batch 1

Five pull requests, in this order: each reads what the ones before it
built.

### 1. Disable

**As the reference:**
- Disable fails (18:74 "But it failed!") when the target has used no
  move, or is already disabled.
- Otherwise it disables the target's last move used, whether it worked
  or not, even one used before a switch. It says 19:592 "{pokemon}'s
  {move} was disabled!".
- It lasts 4 turns, the same effect Cursed Body gives. The move is
  refused at choice and at use (19:595), and its end says 19:598.
- A switch ends it silently.
- It goes through a substitute (data flag).

**Built from:**
- `effects/disable.gd` as it is: the choice, the use, the end, the
  4 turns;
- `battler.last_used()`; the history already outlives a switch, as the
  reference's does;
- the `_unstackable` AI weighing.

**Departure:** a Disable that would block nothing fails, with 18:74.
That covers Struggle, and a move the target doesn't know (one called by
Mirror Move).
- Why: Better than the reference: it says "…'s Struggle was disabled!"
  and nothing is ever blocked.

**Cursed Body becomes exact:** it acts only on a blow that made contact,
as the reference's does. RCT-052 says so, and its test changes.

**Spec:**
- MOV-084: Disable disables the last move.
- MOV-085: when Disable fails.
- HLD-035 to HLD-037, the effect, move next to them.
- RCT-052: the contact.

### 2. Heal Block

**As the reference:**
- It hits every adjacent foe, saying 19:884 "{pokemon} was prevented
  from healing!", for 5 turns. Nothing makes it fail, and it goes
  through a substitute.
- A second use renews the 5 turns and says its line again.
- Moves flagged `heal` are refused at choice and at use, with 19:893
  "{pokemon} can't use {move} because of Heal Block!". This includes
  the drain moves.
- Heals in battle:
  - refused with 19:890: Rain Dish, Ice Body, Dry Skin hit by a Water
    move;
  - refused silently: Leftovers, Dry Skin in the rain, Grassy Terrain,
    Leech Seed, a drain;
  - never refused: the bag's items, Regenerator.

**Built from:**
- Assault Vest's pattern (`choice_item.gd`) for the refusals;
- the `heal` flag, which the moves' data carries already;
- the name `heal_block`, which the AI reads already.

Every heal path routes through `can_heal`, and each path has its own
test.

**Decided in design 33:** Water Absorb and Volt Absorb under Heal Block
take the move and heal nothing; the reference lets the move hit. They
show their banner, then 19:890, as the reference's Dry Skin does.

**Departures:**
- At choice, the move's name is said.
  - Why: Better than the reference: its line leaves the name blank
    ("…can't use  because of Heal Block!").
- Its end says 19:887 "{pokemon}'s Heal Block wore off!".
  - Why: Better than the reference: Studio has the line, and the
    reference never says it.

**Spec:**
- MOV-086: Heal Block and its 5 turns.
- BTL-134: the heals refused, with or without words.
- RCT-004: the Heal Block case.
- HLD-004: Leftovers under Heal Block.

### 3. Substitute

**As the reference — the move:**
- Its PP are spent first.
- It fails when:
  - the max HP is below 4: "X used Substitute!", then 18:74;
  - the HP are at a quarter of the max or less: 18:129 "But it does not
    have enough HP left to make a substitute!";
  - there is already a doll: 19:788 "{pokemon} already has a
    substitute!".
- Otherwise:
  - the user loses ⌊max HP / 4⌋, with no hook;
  - the doll gets that many HP;
  - Bind on the user ends;
  - it says 19:785 "{pokemon} put in a substitute!";
  - the picture becomes the doll.

**As the reference — a blow** from another Pokémon's move without the
flag:
- Its damage, capped at the doll's HP, goes to the doll. It says 19:791
  "The substitute took damage for {pokemon}!", or 19:794 "{pokemon}'s
  substitute faded!" with the Pokémon's picture back.
- None of these follow:
  - the critical and effectiveness words;
  - recoil;
  - a drain's heal;
  - added effects;
  - the reactions to damage (Cursed Body, Rocky Helmet, the contact
    abilities).

**As the reference — the rest:**
- A status condition from such a move says 19:24 "But it failed to
  affect {pokemon}!".
- A stat change from such a move is refused.
- The holder's own move shows the Pokémon's picture, then the doll
  again. With no animations, as the engine plays, each change is
  instant.
- A switch ends the doll silently.
- The engine's moves that test the doll themselves, as the reference's
  do:
  - Leech Seed;
  - Smack Down;
  - Dragon Tail (no drag);
  - Heal Pulse;
  - Thief, Trick and Pluck (the item is kept);
  - the type-adding moves;
  - Rattled.

  Every other move goes through, Heal Block included.

**Built from:**
- the battle screen's `form` path, for the picture;
- the status and stat prevention hooks;
- `battle.blows`.

`_BattleFormulas.hurt_by_move` gains the doll's branch: the doll takes
the blow, `after_blow()` is skipped, and the blow stays in
`battle.blows`, marked as taken by the doll.

**Decided in design 33:**
- Intimidate skips a foe behind a doll; the reference lowers its Attack.
- Life Orb's recoil comes after hitting a doll too: it reads the
  action's blows.

**Departure:** a stat move on a doll that changes nothing says 18:74
"But it failed!".
- Why: Better than the reference: after "X used Leer!", nothing is said.

**The doll's picture:**
- The `battle` config gets `substitute_front` and `substitute_back`:
  paths, like `player_picture`.
  - Studio's import fills them with the pictures the reference uses,
    which Studio's projects carry: `graphics/pokedex/pokefront/substitute.png`
    and `graphics/pokedex/pokeback/substitute.png`.
  - A game with its own art names its own files there. Pokémon Mirage,
    for one, would point them at its pack's `pokefront/substitute.png`
    and `pokeback/substitute.png`.
- Empty: the Pokémon's picture stays, and the words still come.

**Spec:**
- MOV-087: the move.
- BTL-135: the doll takes the blow.
- BTL-136: what it keeps off.
- BTL-137: its picture.
- ABL-012 and ABL-014: Intimidate.
- HLD-008 and HLD-009: Life Orb.
- One requirement for each engine move that tests the doll.

### 4. Leech Seed, with Big Root

**As the reference — the move:**
- It says 19:210 "It doesn't affect {pokemon}..." on a Grass type, on
  one already seeded, or on one behind a doll.
- Otherwise it says 19:607 "{pokemon} was seeded!".

**As the reference — at each end of turn,** in the seeded Pokémon's own
band:
- With Magic Guard, nothing happens, silently.
- Otherwise it says 19:610 "{pokemon}'s health is sapped by Leech
  Seed!", and the seeded Pokémon loses ⌊max HP / 8⌋, at least 1.
- The Pokémon now on the seeder's place is healed by as much, even when
  the seeded one had fewer HP left. Only if it heals, 19:905 "{pokemon}
  had its energy drained!" is said of the seeded one. A full HP bar or
  Heal Block says nothing.
- The seeded Pokémon's switch ends it.

**Built from:**
- `effects/bound.gd`, as a model;
- `_BattleHealth.drain()`, given the move;
- `battle.active(side, place)`;
- `can_heal`;
- the substitute's test.

**Decided in design 33:** Big Root strengthens the drain (× 1.3).
- The effect passes its move to the drain, so `big_root.gd` stays as it
  is.
- The reference passes none, so its Big Root leaves the drain as it is.
- HLD-040 gets the case, with its Why.

**Spec:**
- MOV-088: the seeding.
- MOV-089: the drain.
- HLD-040: Big Root.

### 5. Pay Day

**As the reference:**
- Only a Pokémon of the player's party scatters coins, and only once its
  blow has hurt a target. A blow on a doll scatters none.
- Each use adds the user's level × 5, and says 18:128 "Coins were
  scattered everywhere!".
- In a trainer battle, the coins join the prize before it is doubled
  (Amulet Coin, Luck Incense), and the prize's line 18:60 says the sum.
- In a wild battle won, fled from by the foe, or ended by a capture, the
  coins come after the experience, not doubled, with 18:61 "{player}
  picked up ${money}!".
- Running away or losing gives nothing.

**Built from:**
- `battle.prize` and its payment, which already serves wild battles;
- `prize_items`;
- the bag's cap.

New: `battle.coins`, and the wild line.

**Spec:**
- MOV-090: the coins.
- TRN-086: their payment in a wild battle.
- TRN-011: the coins in the prize.

## Later batches

Each batch is read from the reference first, as batch 1 was. These come
from design 33's waiting list, with what step 1 to 8's effects will do
once they come.

| Batch | Moves and effects | What they meet | Hooks into |
|---|---|---|---|
| 2 | Attract, Taunt; Aroma Veil; Mental Herb | Oblivious cures them after an action | `on_post_action_event`; Assault Vest's refusal; one "mental" list (Attract, Taunt, Encore, Torment, Disable, Heal Block) read by Oblivious, Aroma Veil and Mental Herb |
| 3 | Rest, Yawn | their own checks against Sweet Veil; Yawn tests the doll | `status_guard.gd`; the substitute's test |
| 4 | Leppa; Cheek Pouch; Black Sludge; Liquid Ooze | a berry asking for a move has its own rule; today Pluck eats it with no effect | `battle_items.eat()` choosing its move; `can_heal`; the drain |
| 5 | Red Card, Eject Button, Emergency Exit, Suction Cups, Rough Skin, Iron Barbs, the spikes | U-turn reads its target's Red Card; the spikes read "grounded" | `switch_requests`; Rocky Helmet's pattern; `is_grounded()` |
| 6 | Gastro Acid, Klutz, Embargo, Magic Room | brought with the first of them a game needs | one gate in `ability_of()` and `item_of()`, once the direct reads go through it |
| — | Happy Hour, Baton Pass, Infiltrator, Psychic Noise, the healing berries | Happy Hour and Pay Day: their money added to the money won | Happy Hour doubles `battle.prize`; Baton Pass passes the seed and a new doll; the others use `can_heal` and the substitute's test |
