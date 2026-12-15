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
  `PROCEDURES`. Of batch 1, Disable, Heal Block and Substitute have one
  today: Leech Seed fails, and Pay Day hits as `basic`.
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
  - **The substitute's test** (`meets()` of `effects/substitute.gd`)
    says whether a move reaches a target behind its doll. It does not
    when all three hold:
    - the target has the doll;
    - the user is not the target;
    - the move lacks the `bypasses_substitute` flag (Studio's
      `isAuthentic`).
    There is no separate sound test, as in the reference.

## Batch 1

Disable, Heal Block and Substitute are built (MOV-084 to MOV-087,
BTL-135 to BTL-140). Two pull requests are left, Leech Seed then Pay
Day; both read the doll.

**Cursed Body, waiting on Ludovic:** the reference's acts only on a
blow that made contact, the engine's on any blow (RCT-052), as the main
games. It stays as it is until he chooses.

**After a blow a doll took:** a drain gives HP, as the main games; no
recoil, as the reference's, since only one of the three wikis says the
main games give it. Each is one line, `RECOIL_FROM_A_DOLL` and
`DRAIN_FROM_A_DOLL` in `battle_formulas.gd`, with its test (BTL-137).

### 1. Leech Seed, with Big Root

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

### 2. Pay Day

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
