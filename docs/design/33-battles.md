# Battles: what is left

Steps 1 to 9 are built and stated in the spec ([Battles](../spec/battles.md), [Studio screens](../spec/studio-screens.md) and the pages they link); the original design is [archived](archive/33-battles.md).

Two steps are left, one PR each, in this order:

| # | Step | The sample after it |
|---|---|---|
| 10 | **Studio's trainers and the battle words**: the trainers imported, the scripts' battle words, the sample's battle scripts, common event 3's Nuzlocke branch | every battle of the sample starts as in Studio |
| 11 | **Mega Evolution and battle scripts**: the Mega Bracelet, Palbolsky's script, the arena's level cap | the arena's last battles |

## Step 10: Studio's trainers and the battle words

- **The trainers imported**: built, stated in the spec ([Trainers](../spec/trainers.md), TRN-070 to TRN-073).
- **The battle words**: built, stated in the spec ([Event
  scripts](../spec/event-scripts.md) SCR-060 to SCR-066, [Battles](../spec/battles.md)
  BTL-109, [Trainers](../spec/trainers.md) TRN-076, [Studio's
  maps](../spec/studio-maps.md) SMP-036). A gym leader's or the Elite
  Four's troop (`troop_id`) is not read.
- **The result switches, Studio's trainer battle command and its
  branches**: built, stated in the spec ([Battles](../spec/battles.md)
  BTL-108, [Trainers](../spec/trainers.md) TRN-074 and TRN-075, [Studio's
  maps](../spec/studio-maps.md) SMP-024 and SMP-035). Studio's switch 34, a
  wild Pokémon that fled, waits for `foe_fled`.
- **The sample's battle scripts** written by hand (feature 22b).
- **Common event 3's Nuzlocke branch**: built, stated in the spec
  ([Events](../spec/events.md) EVT-085, [The PC](../spec/pc.md) PCS-043,
  [Studio](../spec/studio.md) STU-103 and STU-104, [Event
  scripts](../spec/event-scripts.md) SCR-068, [Studio's
  maps](../spec/studio-maps.md) SMP-037). An event found by its Studio
  name (the branch's `§ Computer`) is not: the import keeps no names, and
  the sample has no such event.
- **The sample**:
  - John, Lucie and Robin see the player, walk up and fight; losing sends
    the player back to the centre;
  - Gary: a battle the player may lose, a rematch;
  - 10 events: `call_battle_wild(:rattata, 30)`, a kept Froslass (its HP
    kept between tries), two bugs together (with step 8).

## Step 11: Mega Evolution and battle scripts

- **Mega Evolution**:
  - allowed by the Mega Bracelet;
  - in the turn after switches and items, before moves;
  - the AI may Mega Evolve from level 4 (`mega` in `ai_levels`, already
    listed, read by nothing yet).
- **Battle scripts**: Palbolsky's script and the hooks it needs.
- **The arena's level cap** (32): a level-capped battle (Marie) writes
  nothing back to the party.
- The sample: the arena's last battles.

## Left from steps 1 to 9

- **A wild battle beside an ally**: the reference turns it on with a game
  variable naming the ally; today an ally fights in a trainer's battle
  only.
- **`foe_fled`**: a result for a wild Pokémon that runs away; and a
  `sound` event kind.
- **Triple battles** (three against three). The reference plays them:
  - A trainer whose battle kind is three, or three trainers on the foe's
    side, makes a triple; its scripts start one with a third trainer, and
    a second ally beside the player (variables 37 and 38, read with 8, 35
    and 36 by its trainer battle command).
  - Its middle place reaches every foe; the side places only the foes in
    front and next to them (a move hitting one foe, the allies an ally
    move can help, Ally Switch failing from the middle).
  - A Pokémon may shift to the middle as its action (its "Shift" choice).
    Once a single Pokémon is left on each side, two places apart, both
    move to the middle by themselves at the end of the turn.
  - Its screen draws smaller HP bars, the camera and the throw of a ball
    by place.
  - Today the engine plays one or two at a time: a third trainer or a
    second ally is not read, and an imported trainer of kind three fights
    one at a time.
- **A frozen Pokémon hit by a Fire move thaws**, as the main games (the
  reference keeps it frozen). Today only Flash Fire thaws its holder.
- **Ground moves on the grounded**: Levitate keeps Ground moves off even
  when its holder is grounded (Gravity, Smack Down, an Iron Ball), and a
  Flying type under Gravity or an Iron Ball too. The reference lets them
  hit both; it waits for one change of the types' factors.
- **Thief's user knocked out** by a Rocky Helmet (or Rough Skin, Iron
  Barbs) takes nothing; the target keeps its item. Today Thief only asks
  whether the target can lose its item.

## Waiting on moves and effects of other features

What step 1 to 8's effects will do once these come:
- Substitute: Intimidate skips a foe behind one; Life Orb's recoil after
  hitting one.
- Attract and Taunt: Oblivious's cures after an action.
- Rest and Yawn: their own checks against Sweet Veil.
- The move Disable (its effect is built, given by Cursed Body).
- Leech Seed: Big Root strengthens its drain, where the reference leaves
  it as it is.
- Heal Block: Water Absorb and Volt Absorb take the move and heal nothing,
  where the reference lets the move hit; Leftovers and the other heals
  refuse it.
- Pay Day and Happy Hour: their money added to the money won.
- A berry asking for a move (Leppa): its own rule; eaten with no effect
  today (Pluck).
- The Red Card (U-turn reads its target's), the Eject Button, Emergency
  Exit, Cheek Pouch, Suction Cups, Rough Skin, Iron Barbs, Black Sludge,
  the spikes (they read "grounded").
- Gastro Acid, Klutz, Embargo, Magic Room: with the first of them that a
  game needs.
- Badges: the money lost reads the `battle` config's `badges_variable`
  (empty: 0 badges) until the engine has badges.

## Not in this feature

Each its own feature: the procedures used by a single move (about 200
moves), the rest of the abilities and items, move animations (none: the
reference's "battle animations off" plays a complete battle), triples
and hordes, roaming Pokémon, the Safari Zone, contests, Z-moves, Dynamax,
the PC's screen.
