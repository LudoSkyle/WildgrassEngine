# Battles: what is left

Steps 1 to 8 are built and stated in the spec ([Battles](../spec/battles.md) and the pages it links); the original design is [archived](archive/33-battles.md).

Three steps are left, one PR each, in this order:

| # | Step | The sample after it |
|---|---|---|
| 9 | **Studio's look of the battle**: the sample's pictures and positions, its transitions, its experience screen | the battle looks as in Studio |
| 10 | **Studio's trainers and the battle words**: the trainers imported, the scripts' battle words, the sample's battle scripts, common event 3's Nuzlocke branch | every battle of the sample starts as in Studio |
| 11 | **Mega Evolution and battle scripts**: the Mega Bracelet, Palbolsky's script, the arena's level cap | the arena's last battles |

## Step 9: Studio's look of the battle

The engine's look stays the main games' single screen (decision 5). Step
9 brings Studio's, its pictures read from the sample. Built:
`WgStudioBattleScreen` draws the box, the bars (the EXP gauge across its
88 pixels), the four buttons, the moves and a double's targets as the
reference's, "What will {pokemon} do?" unsaid, the Y and X buttons and
X's move description, an ability's and an item's banner by its
Pokémon's place, the party balls and the ball thrown on its item's
sheet (Studio screens' page, SSC-090 to 100). The engine's look has the
description too, a plain panel at the reference's place with the type
and the PP (BTL-094. Why: the engine handles all the reference does, and
the main games show a move's details in battle too). Both looks throw
the ball the reference's way at its timings (BTL-096. Why: step 4's
throw had no opening, closing nor breaking, which the reference and the
main games have). Both open from black, the player's picture from behind
leaving as its first Pokémon is thrown, each Pokémon going out of its
ball at the reference's timings (BTL-098. Why: step 4 opened at once,
with no picture of the player, the Pokémon out of a ball of its own way;
the main games open so too); the picture is read as each battle plays,
the config's through a hook, Studio's actor 1's battler or the player's
appearance set (BTL-099, SSC-102). A trainer's battle opens on the
sixth generation's VS in both looks, its artwork small then big, gone as
it sends out, back at the end, a trainer without artworks showing its
`picture` on the box (BTL-100, SSC-103, TRN-018, TRN-058. Why: step 7c
slid the picture in and out, black; the main games show the VS from the
sixth on). A Pokémon called back goes into its ball as its words are said
(BTL-101. Why: step 4 shrank it after its words, with no ball); the
ally's picture stands beside the player's and leaves with it (TRN-069);
one sent out mid-battle comes out of its ball as its words are said
(BTL-102). A trainer's battle of another transition id than 0 opens as
the first games' in both looks, no VS (BTL-103. Why: the reference's
screen follows its transition's generation). Studio's transitions into
a battle are drawn over the map, every id of the reference's, wild and
trainer's, chosen by variable 31 (BTL-097, SSC-101); a gym leader's and
Team Rocket's read the trainer's `vs_bar` and `mugshot`, empty until
step 10's import. Studio's experience screen shows the gains of an
action, or of the end of a turn, at once, as the reference's (SSC-104);
the end of the turn gives together after its last effect in both looks
(BTL-062. Why: it gave each foe's as it fell; the reference groups
them). The bag keeps the last item used in a battle; X on the menu shows
it and uses it again in both looks (BTL-104, SSC-105. Why: the bag kept
nothing; the reference and the recent main games have the shortcut);
Studio's bag says "Use" in a battle (SSC-018). Studio's buttons and
moves go out to the right before what the choice does, its bars slide in
and out, its message window fades, as the reference's (SSC-107, SSC-108,
SSC-109). Studio's setting goes in the import's message and the wiki's
table once nothing of the engine's look is left in it.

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
  | `artwork_big`, `artwork_small` | `resources.artworkFull`, `resources.artworkSmall` |
  | `vs_bar`, `mugshot` | `graphics/battlebacks/vs_bar/`: `bar_dpp_<battler>`, else `bar_hgss_<battler>`; `mugshot_<battler>` (`<battler>`: `resources.sprite`), as the reference finds them |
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

## Left from steps 1 to 8

- **A wild battle beside an ally**: the reference turns it on with a game
  variable naming the ally; today an ally fights in a trainer's battle
  only.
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

What step 1 to 8's effects will do once these come:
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
