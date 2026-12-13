# Battles: what is left

Steps 1 to 10 are built and stated in the spec ([Battles](../spec/battles.md), [Studio screens](../spec/studio-screens.md) and the pages they link); the original design is [archived](archive/33-battles.md).

One step is left:

| # | Step | The sample after it |
|---|---|---|
| 11 | **Battle scripts**: Studio's words for Palbolsky's script (Mega Evolution, the level cap, a trainer described by hand and a battle's own script are built: [Battles](../spec/battles.md#mega-evolution), [Battle scripts](../spec/battles.md#battle-scripts), [Trainers](../spec/trainers.md)) | the arena's last battle |

## Step 11: battle scripts

- **Studio's words for a battle's script**: `BattleInfo.battle_id` naming
  the game's battle script written by hand, the import writing those to
  write and keeping the lines they say; `BattleInfo.add_trainer`, its
  party a list a script edits; `receive_pokemon_sequence` (the reward, its
  PP full); the reference's `@name` shared by a list's scripts;
  `$trainer.playing_girl`.
- The sample: the arena's last battle (Palbolsky's) and its reward.

## Left from steps 1 to 10

- **An event found by its Studio name**: the reference's scripts look for
  an event by its name (common event 3's Nuzlocke branch walks the player
  to `§ Computer`); the import keeps no names. The sample has no such
  event.
- **The Nuzlocke mode itself**: today only common event 3's branch, after
  a battle lost, is played.
- **A gym leader's or the Elite Four's troop** (`troop_id` of the battle
  words) is not read.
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
- **A speaker in a battle's message**: a battle's script's line naming
  its speaker (`[speaker=Palbolsky]`) shows no name; the reference's
  battle box shows it.
- **An effect tied to a place**: an effect's stat modifier does not know
  whose stat it is, so a battle's script doubling the player's first
  place's stats (the reference's crowd) doubles its side's, the same in a
  single battle.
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
