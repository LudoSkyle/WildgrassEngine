# Battles: what is left

Steps 1 to 7 are built and stated in the spec ([Battles](../spec/battles.md) and the pages it links); the original design is [archived](archive/33-battles.md).

Four steps are left, one PR each, in this order:

| # | Step | The sample after it |
|---|---|---|
| 8 | **Doubles**: two against two, targets, an ally, two trainers, two wild Pokémon | the arena's double battles, the two wild double groups |
| 9 | **Studio's look of the battle**: the sample's pictures and positions, its transitions, its experience screen | the battle looks as in Studio |
| 10 | **Studio's trainers and the battle words**: the trainers imported, the scripts' battle words, the sample's battle scripts, common event 3's Nuzlocke branch | every battle of the sample starts as in Studio |
| 11 | **Mega Evolution and battle scripts**: the Mega Bracelet, Palbolsky's script, the arena's level cap | the arena's last battles |

## Step 8: doubles

What the sample fights two at a time:
- 2 of the route's 26 wild groups;
- an event's two bugs together;
- the arena: a lone trainer fighting double, two trainers, an ally
  against one or two.

The battle:
- Two battlers a side, each choosing; targets chosen among the foes and
  the ally, as each move's `target` says.
- One order for a turn, as today: switches, items, Mega Evolution (step
  11), then moves by priority and speed, a tie drawn.
- **Wild doubles**: `start_wild` reads `others` from the encounter
  (feature 31); today it fights the first only. The others are seen in
  the Pokédex once the battle shows them.
- **Trainers**: `WgTrainer` gets `double` (a lone trainer fighting two at
  a time); `WgBattleSetup.trainers` holds two; an allied trainer fights
  beside the player.
- **The AI**, level 5 and up, chooses the target (`target` in the
  `battle` config's `ai_levels`, already listed, read by nothing yet).
- **The bag**:
  - a ball against two foes is refused (Studio's `20:50`);
  - an item leaves the bag when chosen; it is given back when the
    second battler's choice is cancelled, as the reference's.
- **What waits for doubles today**:
  - Follow Me redirects moves (a single battle: it fails, `failing`);
  - the combined Pledges (a single battle: a special move of 80, as
    `basic`);
  - Heal Pulse heals an ally (a single battle: the foe);
  - Telepathy guards against an ally's moves; Plus and Minus;
  - a move's added effect on its user (`self_stat`, `self_status`) comes
    once if one target's draw works, so on several targets its chance
    grows (1 − (1 − p)ⁿ): look at it again.
- **Words**: the Studio layer's trainer lines take their singular (the
  trainer is one); two trainers take the plural.
- **Later**: a wild battle beside an ally (the reference turns it on with
  a game variable naming the ally); today an ally fights in a trainer's
  battle only.

## Step 9: Studio's look of the battle

The engine's look stays the main games' single screen (decision 5). Step
9 brings Studio's, its pictures read from the sample:
- **The reference's places**: the message box (y 188–240) covers the
  player's bar (y 198) and its menu, so the bar is hidden while the
  player chooses (its HP with the Y key), and "What will {pokemon} do?"
  is not said.
- **The transitions**: Studio's sheets, the wild one's (three white and
  three black flashes, with its picture sheet) and the trainer's slide;
  a game's own through `wildgrass/screens/battle_transition`.
- **The experience screen** (the engine's EXP gauge in the player's bar
  until then).
- **The battle bar's EXP gauge** fills all its 88 pixels; the
  reference's fills 58.
- **The ball** (`graphics/ball/`, 32 cells) at the catch's timings
  (step 4).
- **The ability and item banner**: Studio's pictures
  (`battle/ability_bar_*`).
- **The trainer**: its picture's slide and the party balls in Studio's
  look.
- **The bag in battle**, and **the last item used**: the reference's X
  key in the choice uses the last ball or item again, with Studio's
  choice screen; the bag keeps nothing until then.

## Step 10: Studio's trainers and the battle words

- **The trainers imported**: a source of `Wildgrass.battles.trainers`
  (`add_source()`), each `WgTrainer` field from Studio's:

  | Field | Studio's |
  |---|---|
  | `id` | `dbSymbol` |
  | `title` | `classSymbol`'s class, file 78 |
  | `name` | file 62 |
  | `party` | `party` |
  | `bag` | `bagEntries` |
  | `ai` | `ai` |
  | `money` | `baseMoney` |
  | `won_text`, `lost_text` | files 48 and 47 (`won_text` is the reference's `defeat_text`) |
  | `picture` | `resources.sprite` |
  | `music`, `won_music`, `lost_music`, `eye_music` | `resources.musics` |

- **The battle words in GDScript**, for a developer's scripts:
  `start_trainer_battle` and its variants (two trainers, an ally),
  `trainer_eye_sequence`, `call_battle_wild`. Studio's trainer battle
  command, read raw today, becomes `WgEventTrainerBattle`.
- **The result switches** (Studio's wild fled, player fled, defeat,
  victory, catch): `caught` is its own result and sets the switch `38`;
  the reference takes no branch after a catch.
- **The sample's battle scripts** written by hand (feature 22b).
- **Common event 3's Nuzlocke branch** (the PC).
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

## Left from steps 1 to 7

- **`foe_fled`**: a result for a wild Pokémon that runs away; and a
  `sound` event kind.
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

What step 1 to 7's effects will do once these come:
- Substitute: Intimidate skips a foe behind one; Life Orb's recoil after
  hitting one.
- Attract and Taunt: Oblivious's cures after an action.
- Rest and Yawn: their own checks against Sweet Veil.
- The move Disable (its effect is built, given by Cursed Body).
- Leech Seed: Big Root strengthens its drain.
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
