# Moves and abilities still without effect

Design 39 built the moves with a rule of their own, batch by batch. Studio's
data still has 157 moves whose procedure the engine lacks and 102 abilities
with no effect. Today such a move hits as `basic` when it has power and
fails ("But it failed!") when it has none; such an ability does nothing.
This note batches them all, each read in the reference first.

The 17 Z-moves stay out (design 33, *Not here*: they do nothing in the
reference either).

## The frame

- **One pull request per batch.** Each batch brings its specs, tests and
  mutation runs, as design 39's did.
- **Reference first.** Each item below was read in the reference. A batch
  is built as the reference does it. The two-of-three wiki check (the main
  games' rule, kept only when two wikis affirm it and none contradicts)
  runs when the batch is built, not here.
- **Visible choices.** They are listed under each batch: a place where
  the reference has nothing, where it looks odd, or where the main games
  are believed to differ. Unless the batch says otherwise, the build keeps
  the reference. It departs only when two wikis confirm the main games'
  rule and none contradicts. A departure carries its "Why: Better than the
  reference: …" line.
- **Reference slips.** A slip that lands on the wrong text or the wrong id
  is fixed, with its Why line, as the standing rule says. They are listed
  in *Slips fixed*.
- **Procedure names.** A procedure takes Studio's battle method without
  `s_`, one file in `battle/procedures/`, registered in `PROCEDURES`. Where
  the reference serves two methods with one class, the engine registers
  its existing script under the second name.
- **Abilities.** An ability is one entry in `own_effects.gd`. Several
  abilities that differ only by a row share a script, as `stat_boost.gd`
  does today.

## Shared tools

Each tool comes with the first batch that needs it. **Later batches use
it, and no second way is added.**

| Tool | What it is | First batch | Also used by |
|---|---|---|---|
| `usable()` | a public check on `WgMoveProcedure`, "But it failed!" before any reach (`_may_be_used` is private and list-driven today) | 5 | 10, 13, 14, 24, 29 |
| A sure effect | `basic.gd` reads a `sure_effect` flag in `effect_working`: no draw, as the reference's sure-effect moves (Pay Day and Thief override it one by one today) | 11 | 12, 14 |
| The blows taken | per battler, the HP it lost by turn, from whom and by which move, whether it fainted (`damage_taken`), written where `hurt()` lowers the HP; a doll's blow is not in it, as the reference's | 4 | 14, 16 |
| History reads | on `WgBattler`: the last use failed (`last_failed()`), a move chosen and used this battle, a switch aside (`has_used()`, a move another called left out), as the reference's; the use just before in the turn is `attack_order` and `planned_move`; uses in a row are counters on effects, as the reference's (batch 6) | 5 | 6, 18 |
| The action queue | `_play_actions()` plays a queue that can be changed: play next, play last, add, replace | 15 | 16, 19 |
| Stage tests and writes | a silent "could this stage change?" (bounds, Contrary, Clear Body, Mist, the doll), and a direct write for swaps, copies and inversions that says its `stat` events | 23 | 24, 29, 36, 39, 40 |
| Allies' abilities | `each_effects()` adds the allies' ability effects that reach allies (the reference's `affect_allies`); Sweet Veil and Aroma Veil move to it | 31 | 32, 36, 40, 41 |
| The item used up | the last item its holder used up or ate, kept apart from an item given or taken | 13 | 41 |
| The battle's place | a setup field drawn from the map's tags, the terrain first | 12 | 17, 21 |
| Calling another move | one helper: no PP, unstoppable, its replacement line (18:126 "Waggling a finger let it use {move}!"…), a random target when none; one exclusion table per caller in `battle_config.gd`, as `copycat_excluded` | 17 | — |
| Setting types | a setter on `WgBattler` that clears the added type and keeps Transform's `_own_types` right; a "types can't change" gate reading Multitype and RKS System (batch 8) | 10 | 21, 27 |
| Changing an ability | `can_change()` with `UNCHANGEABLE`, `UNRECEIVABLE` (the reference's own; Trace's `UNCOPIABLE` can't serve) and `KEPT_FROM`; `give_ability()` and `swap_abilities()`, their banners and words | 22 | 40 |
| Toggling a field or side effect | find it, refuse or end it, or add it with its turns | 25 | 26 |
| The weather felt | a hook told when the weather starts, ends, is cleared or is masked (Air Lock), and a "counts as sun / as rain" reader for every reader of the weather | 30 | 40 |
| Acting asleep | one test beside `SLEEPING_MOVES`: asleep, or Comatose | 1 | 10, 17, 28, 29 |
| Changing form | banner, `change_form()`, its `form` event and words; `schooling.gd` made the base of the forms by HP | 8 | 9, 40 |
| A terrain's start | in `effects/terrain.gd`, as the weather's `start()`, shared with `procedures/terrain.gd` | 34 | — |
| Reflecting a move | in the procedure's chain, once accuracy, immunity and Protect are tested: the targets whose effects send it back (`on_move_reflection`, `reflectors()`) have it played by them on its user; Snatch's thief swapped in as its user in `use_move()` (`snatcher()`), its target marked `snatched` | 20 | 38 |

## Slips fixed

- Fairy Aura says 19:1205, the wild foe's line, of its own holder. The
  base is 19:1204 "{pokemon} is radiating a fairy aura!" (batch 31).
- Big Pecks says 19:201, Attack's line. Defense's is 19:204 "{pokemon}'s
  Defense was not lowered!" (batch 36).
- Shields Down says 18:290 and 18:291, which do not exist. Its words are
  60:360 "Shields Down deactivated!" and 60:361 "Shields Down activated!"
  (batch 40).
- Assist's and Metronome's exclusion lists spell `destiny_bound`, so they
  can call Destiny Bond. The engine's lists spell `destiny_bond`, as
  Copycat's does (batch 17).
- Silvally's held memories list `electry_memory`. Studio's item is
  `electric_memory`, so the Electric Memory can be taken today:
  `held_by_species` in `battle_config.gd` copied the slip (batch 8).

## The AI reads the move played

The AI weighs the move known, not the move played (`played_move()`), so
it reads a type the use changes as the move's own: Weather Ball, Hidden
Power, Judgment, Multi-Attack, Revelation Dance, Natural Gift and Techno
Blast (and Photon Geyser's category). It should weigh the move as
`played_move()` gives it, then with the type its user's effects give it.

Proposal: batch 33 does it. Aerilate, Galvanize, Pixilate, Refrigerate
and Normalize change a move's type as it is played too, so the AI reading
the type played belongs with them; the moves above are all in by then.

## The moves

### Batch 1: Thrash, Dream Eater

Both reuse a built script. Thrash is the reference's Outrage class:
`outrage.gd` registered as `thrash`. Dream Eater is Absorb's class with a
sleep gate: it fails ("It doesn't affect…") unless its target acts asleep.
Acting asleep comes with this batch.

Visible choices: none beyond the reference.

Batch 1 is built (MOV-030, MOV-200), as the reference's. Acting asleep is
`acts_asleep()` of `WgBattle`, beside `SLEEPING_MOVES`.

### Batch 2: Facade, Brine, Venoshock, Hex, Smelling Salts, Wake-Up Slap

Power ×2 on a test of the target or the user: Facade (burnt, poisoned,
paralysed; its burn halving already skipped), Brine (target at half HP or
less), Venoshock (target poisoned), Hex (target with a status), Smelling
Salts (paralysed, then cured) and Wake-Up Slap (asleep, then woken).
Hooks: `power_of()` as `stomp.gd`, `deal_effect` and `cure()`.

Visible choices:
- Venoshock and Hex: the reference doubles the damage, the main games the
  power; the rounding differs by a point.
- Hex on a Comatose target with a status counts both in the reference (×4).
- Smelling Salts and Wake-Up Slap through a doll: the reference doubles
  but cures nothing behind it (the doll drops the target); the main games
  are believed not to double either.
- Wake-Up Slap on Comatose: the reference says "woke up!" though nothing
  changes; the main games double it, silent.

Batch 2 is built (MOV-201 to MOV-203). Venoshock and Hex double their
power, as the main games (two wikis); Hex's Comatose doubling stays on the
damage, as the reference's. A doll's blow is doubled against but cures
nothing, as the engine's doll rule. Wake-Up Slap reads acting asleep:
Comatose comes with batch 10, and its "woke up!" choice with it.

### Batch 3: Electro Ball, Gyro Ball, Return, Frustration, Acrobatics

Power from a stat, the friendship or the held item: Electro Ball (by the
Speed ratio), Gyro Ball (the target's Speed over the user's), Return and
Frustration (the friendship), Acrobatics (doubled with no item).

Visible choices:
- Electro Ball: the reference's thresholds are strict, so exactly 4× the
  Speed gives 120, not 150 (and each step one band lower).
- Gyro Ball: the reference has no cap at 150 and gives 0 to a slower
  target; the main games give 25 × the ratio + 1, at most 150.
- Return and Frustration: the reference doesn't round the power down, and
  Frustration at full friendship has 0 power; the main games round down,
  at least 1.

Batch 3 is built (MOV-204 to MOV-207). Electro Ball's bounds, Gyro Ball's
ratio and bounds, and Frustration's 1 at full friendship follow the main
games (two wikis each). Return and Acrobatics are the reference's; the
power rounded down is the reference's too in practice, as each effect on
the field floors the power it is given.

### Batch 4: Assurance, Avalanche, Revenge, Payback, Retaliate

Power ×2 from who hurt whom this turn, or who fainted last turn. The
shared tool *the blows taken* comes with this batch.

Visible choices:
- Payback: the reference doubles when anyone hurt the user before it this
  turn; the main games when the target moved first, damage or not.
- Retaliate: the reference reads the player's side for both sides (a foe's
  Retaliate doubles when the player's Pokémon fainted); the main games read
  the user's own side.

Batch 4 is built (MOV-208 to MOV-211). Payback reads the order and
Retaliate its user's own team, as the main games (two wikis each);
Revenge, Avalanche and Assurance are the reference's.

### Batch 5: Stomping Tantrum, Last Resort, Fusion Flare, Fusion Bolt

Each reads the move history. Last Resort fails unless every other move of
the user was used; the two Fusions double after the other one; Stomping
Tantrum doubles after its user's last move failed. `usable()` and the
history reads come with this batch.

Visible choices:
- The reference keeps a Pokémon's history across a switch: Last Resort and
  Stomping Tantrum count uses before it left; the main games start again.
- Stomping Tantrum: the main games don't double after a turn the user
  could not move (asleep, flinched); the reference does.
- Fusion Flare and Fusion Bolt: the reference reads the partner's last
  success on any turn; the main games, the use just before in the turn.

Batch 5 is built (MOV-212 to MOV-215), all as the reference: no two
wikis settle any of its visible choices. `usable()` is public, Follow Me
and Last Resort override it. The history marks a move another called
(`called`), which Last Resort doesn't count. The AI weighs Last Resort low
while it would fail, as the reference's; it doesn't filter its moves on
`usable()`, as Protect's and Follow Me's read the turn's order, unknown
when moves are chosen, and Protect's draws its chance.

### Batch 6: Fury Cutter, Echoed Voice, Rage

Power or a stage from uses in a row: Fury Cutter doubles to 160, Echoed
Voice grows on a field count, Rage raises Attack while it is hit.

Visible choices:
- Rage: a missed Rage keeps it raging in the reference; the main games end
  it once another move is chosen.
- Echoed Voice: a failed use may not count in the main games.

Batch 6 is built (MOV-216 to MOV-218), as the reference but Echoed
Voice's power with no echo on the field (40, as the main games: two
wikis); no two wikis settle its other visible choices. The uses in a row are counters on
effects, as the reference's: Fury Cutter's on its user, Echoed Voice's on
the field, Rage's on its user.

### Batch 7: Psywave, Endeavor, Final Gambit, Trump Card, Magnitude, Triple Kick, Present

Damage set by the move, or power known only during the use: Psywave (0.5
to 1.5 × the level), Endeavor (the target down to the user's HP), Final
Gambit (the user's HP, then it faints), Trump Card (by the PP left),
Magnitude (4 to 10, drawn), Triple Kick (10, 20, 30, each with its own
accuracy), Present (40, 80, 120 or a heal). Magnitude joins Earthquake in
`out_of_reach_doubled["dig"]`.

Visible choices:
- Final Gambit: the reference faints its user before the hit; the main
  games hit first.
- Endeavor goes past a doll in the reference; the main games stop at it.
- Magnitude: the reference draws once and gives the second target of a
  spread use 70; the engine draws once a use for all.
- Triple Kick: the reference says the effectiveness after the third kick
  only.

Batch 7 is built (MOV-219 to MOV-225), as the reference but Magnitude's
power on a second target (the magnitude drawn, not 70); no two wikis
settle its other visible choices: Final Gambit faints its user first,
Endeavor goes past a doll, Triple Kick says the effectiveness at the
third kick only, Psywave may deal 0 at level 1. The draws ride on a copy
of the move played (Magnitude's, Present's), as Weather Ball's type; the
AI reads Magnitude at 70 and draws Present's power of its own, as the
reference's. Triple Kick and Endeavor bring the reference's AI weighings.

### Batch 8: Judgment, Multi-Attack, Revelation Dance, Natural Gift, Techno Blast, Multitype, RKS System

The type from the held item or the user: plates, memories, drives, the
user's first type, a berry's type and power. Multitype and RKS System give
the form of the held plate or memory at the battle's start, and keep the
types from changing. Hooks: the played move's copy (Weather Ball's
`type_kept`), item-to-type tables imported from Studio's items. Changing
form comes with this batch.

Visible choices:
- The reference reads the item held, so Klutz, Embargo and Magic Room
  don't stop Judgment, Multi-Attack or Natural Gift; the main games are
  believed to.
- Multi-Attack: 90 power in Studio, 120 in the main games since Gen 8.
- Techno Blast: the reference refuses it to all but Genesect (as Dark Void);
  the main games let a Sketch or Mimic user use it as Normal.

Batch 8 is built (MOV-226 to MOV-229, ABL-075, ABL-076), as the reference
but Multitype's and RKS System's form, taken as the battle starts from
the ability (the reference sets it by species as the game loads or a
battle ends). No two wikis settle its visible choices: Judgment,
Multi-Attack and Natural Gift read the item held, Techno Blast the item
that works and from Genesect alone, Natural Gift's berry is used up by
its blow only. The tables are the `battle` config's `plate_types`,
`memory_types` and `drive_types` (Studio's items carry no type); Natural
Gift's type and power come from Studio's berries. Changing form is
`battle_forms.gd`'s `change()`, which Schooling uses; the base of the
forms by HP waits for its second user (batch 40). The memory slip is
fixed.

### Batch 9: Foul Play, Photon Geyser, Flying Press, Fell Stinger, Flame Burst, Relic Song, Tri Attack

Inputs to the damage, and extras after the hit: Foul Play uses the
target's Attack, Photon Geyser the higher of the user's two attacks and
goes past abilities, Flying Press adds Flying's factor, Fell Stinger
raises Attack by 3 on a knock-out, Flame Burst hurts the target's allies
by 1/16, Relic Song turns Meloetta's form.

Visible choices:
- Foul Play on a critical hit: the reference drops the target's raised
  Attack too; the main games keep it.
- Relic Song: the reference never turns Pirouette back to Aria.
- Tri Attack: Studio's data gives it no status, so the reference's branch
  never acts; the main games give a 20 % chance of paralysis, burn or
  freeze. Proposal: the correction table, as Ice Hammer's.

Batch 9 is built (MOV-230 to MOV-236), as the reference but two rules
Poképédia and the Pokémon fandom wiki both give: Relic Song turns
Pirouette back to Aria, and Flying Press doubles its power, not its
damage, against a Minimized target, as Stomp. No wiki settles Foul Play's
critical hit, which leaves the target's stages out, raised or lowered.
Foul Play's stats come through `damage()`'s `attacker`; Photon Geyser's
category is set on the move played and it joins `BREAKING_MOVES`; Moxie
waits for Fell Stinger's +3; Meloetta takes its own form back as it leaves
the field (`left_field()` of `battle_forms.gd`). Tri Attack is `basic`
under its own name: the correction table gives it its 20 % and three
statuses (STU-190), drawn for each target as every move's (MOV-004).

### Batch 10: Snore, Sucker Punch, Synchronoise, Fake Out, Burn Up, Comatose

"But it failed!" gates before the move: Snore (awake), Sucker Punch (the
target uses no damaging move), Synchronoise (no shared type), Fake Out
(not its first turn), Burn Up (not Fire; then its Fire type lost; setting
types comes with this batch). Comatose makes its holder act asleep for
every reader and keeps the statuses off.

Visible choices:
- Sucker Punch: the main games also fail when the target already moved;
  the reference doesn't.
- Synchronoise: the reference lets a single-type user share a type with
  any single-type target.
- Comatose's 59:1906 "{pokemon} is drowsing!" as it comes in is unused by
  the reference; the main games say it.

Batch 10 is built (MOV-237 to MOV-241, ABL-077), as the reference but
Synchronoise, which hits only a Pokémon of one of its user's types, as
Poképédia and the Pokémon fandom wiki give. No two wikis settle Sucker
Punch on a target that already moved, Comatose's words as it comes in, nor
Wake-Up Slap's "woke up!" on Comatose: each stays the reference's. Comatose
acts asleep (`acts_asleep()`) and keeps every major status off, Rest's and
Yawn's too, even from a mold breaker. Fake Out joins `FIRST_TURN_ONLY`;
Burn Up reads its user's types on the move played, before Protean, and
takes the type off with `set_types()` of `WgBattler`, which Protean now
uses too. A pure Fire user is left with no type, as the reference's.

Left for later:
- Protean's banner still shows before Burn Up fails: the engine tells
  Protean before a move's `usable()`, for every move.
- Fake Out through Instruct waits for Instruct (batch 15).
- The reference's Snore AI reads the turns slept so far, which the engine
  doesn't count; Snore keeps the default weighing.
- The reference's Burn Up AI weighs it low from a user of its type, the
  wrong way round; not ported. Proposal: weigh it as a blow from a user
  of its type, low from another.

### Batch 11: Feint, Hyperspace Hole, Throat Chop, Core Enforcer, Spectral Thief, Knock Off, Incinerate

The sure effect comes with this batch. Feint lifts Protect and its kind,
19:526 "{pokemon} fell for the feint!". Throat Chop keeps sound moves off
for two turns. Core Enforcer suppresses an ability, as Gastro Acid, on a
target that moved. Spectral Thief steals the raised stages. Knock Off
takes the item (×1.5); Incinerate burns a berry.

Visible choices:
- Hyperspace Hole has no class in the reference: it hits as `basic`. The
  main games lift Protect as Feint does. Proposal: Feint's procedure.
- Core Enforcer suppresses even Multitype or Schooling in the reference;
  the engine's suppression already keeps those (Gastro Acid's
  `UNCHANGEABLE`).
- Spectral Thief: the reference overwrites a higher stage of the user and
  says nothing; the main games add the stolen stages, said.
- Knock Off's ×1.5 against Sticky Hold or a doll: the reference refuses
  it; the main games keep it.
- Incinerate: the reference's burnt berry works again after a switch.

Batch 11 is built (MOV-242 to MOV-248), as the reference but two rules
Poképédia and the Pokémon fandom wiki both give: Spectral Thief steals
before its blow, and Incinerate destroys the berry. Knock Off's words say
both Pokémon's sides (19:1056 to 19:1062), a slip of the reference's
fixed. No two wikis settle Feint's 50 on a target that protected itself,
Knock Off's ×1.5 through Sticky Hold or a doll, Spectral Thief adding the
stages rather than taking them, nor Core Enforcer on Multitype: each stays
the reference's. Hyperspace Hole is Feint's procedure, its power its own.
The sure effect is `sure_effect` of `basic`; Thief, Pay Day, Pluck and the
other procedures that answered `effect_working()` with true use it now.
Feint goes past Quick Guard and Wide Guard (`goes_past_protection` of the
procedure) and lifts them through `lift()` of the protection, the one
Phantom Force's lifting uses. Core Enforcer reads a move used this turn
(`acted`) or a bag item used in the target's place (`used_item`), and
suppresses with Gastro Acid's `suppress()`. Burn Up's AI weighing (batch
10's proposal) is in: a blow from a user of its type, low from another.

Left for later: Crafty Shield isn't in the engine; Feint lifts it with
its batch.

### Batch 12: Pollen Puff, Sparkling Aria, Plasma Fists, Secret Power

A sure effect that depends on the target or the place: Pollen Puff heals
an ally by half instead of hurting it, Sparkling Aria cures the burns of
those it hits, Plasma Fists turns Normal moves Electric for the turn,
Secret Power adds the battle's place's effect. The battle's place comes
with this batch.

Visible choices:
- Pollen Puff on an ally: the reference still runs the blow (a critical
  hit can be said); the main games heal only, failing at full HP.
- Sparkling Aria: Sheer Force and Shield Dust keep the cure off in the
  main games.

Batch 12 is built (MOV-249 to MOV-252, WTR-037), as the reference but two
rules Poképédia and the Pokémon fandom wiki both give: Pollen Puff only
heals an ally, with no blow, and Secret Power's effect is drawn at 30 %
(the reference's 31 %). No two wikis settle Pollen Puff failing at full
HP, nor Sheer Force or Shield Dust against Sparkling Aria, nor Ion
Deluge lasting past the turn: each stays the reference's ("HP is full!",
the cure through both, the rest of the turn). The battle's place is
`place` of the setup, filled as the battle is played from the
`battle_place` tile data under the player (`place_at()` of the
encounters service), and `current_place()` of the battle, the terrain
first; a Studio import writes the reference's system tags' places.
Secret Power's table is the `battle` config's `secret_power_effects`.
Ion Deluge is a field effect Plasma Fists brings through `bring()` of its
procedure, for batch 25's Ion Deluge.

Left for later: the reference's zone places (`building`, `volcanic`…)
have no Studio data; a game sets them through the setup's `place`.

### Batch 13: Fling, Bestow, Recycle, Belch

Held-item moves; the item used up comes with this batch. Fling throws the
item for its power and effect; Bestow gives it; Recycle brings back the
last one used up; Belch fails ("But it failed!") until its user has eaten
a berry.

Visible choices:
- Fling: the reference reads the item held, so Klutz and Embargo don't
  stop it (as Natural Gift, batch 8).
- Recycle: an item given by Bestow counts as used up in the reference, so
  it can be brought back.
- Recycle's line "found one {item}!" is the main games'; the reference's
  is to be read.
- Belch: any berry lost counts in the reference; only one eaten in the
  main games.

Batch 13 is built (MOV-253 to MOV-257), as the reference but four rules
Poképédia and the Pokémon fandom wiki both give: a berry thrown by Fling
acts on its target, Flame Orb, Toxic Orb and Poison Barb thrown follow
the rules of the statuses, a gem used up comes
back by Recycle, and only a berry eaten lets Belch work. No two wikis
settle Klutz, Embargo or Magic Room against Fling, an item given by
Bestow or knocked off coming back by Recycle, nor Recycle's words: each
stays the reference's (Fling throws, both come back, Recycle unsaid). The
item used up is `used_up_item` of the battler, set by `change_item()` of
`battle_items.gd` as an item is lost and cleared as one is held; a berry
eaten marks `ate_berry` in `eat()` and the healing berries'. Fling's
statuses are the `battle` config's `fling_statuses`; an item effect acts
thrown by `on_flung()` (White Herb, Mental Herb).

### Batch 14: Rollout, Ice Ball, Uproar, Bide

Forced uses in a row: Rollout and Ice Ball double five times (Defense Curl
doubles them), Uproar keeps everyone awake three turns, Bide stores two
turns' damage and returns it doubled. Hooks: `forced_move.gd` and
`outrage.gd`'s ending; Uproar's sleep prevention.

Visible choices:
- Bide: typeless in the reference, so it hits a Ghost; the main games keep
  it Normal for immunity.
- Uproar: the reference keeps everyone awake after an Uproar stopped
  early, and says "calmed down." on any failure.

Batch 14 is built (MOV-258 to MOV-261), as the reference throughout: no
two wikis settle Bide against a Ghost or Protect, sleep ending Bide, nor
the hush after an Uproar stopped early, so each stays the reference's
(Bide typeless past Protect, every pause, the hush kept). Their effects
are `forced_move.gd`'s, its name kept, `effects/rollout.gd`,
`effects/uproar.gd` and `effects/bide.gd`; with `pauses`, a forced move's
turns wait while its holder is asleep, frozen or flinched (Outrage's and
the two-turn moves' don't). Uproar's hush is the field's
`effects/uproar_quiet.gd`; Rest asks `roaring()` of `procedures/uproar.gd`,
as the reference's. Bide stores and aims by the blows taken
(`damage_taken`): a Pokémon whose move missed its user is not its target,
where the reference's reads the moves aimed. A procedure says its own
"used" line by `say_used()`; Bide's are its storing and unleashing words.

### Batch 15: Pursuit, Round, After You, Quash, Instruct

The action queue comes with this batch. Pursuit hits a Pokémon leaving
first, doubled. Round pulls its allies' Rounds forward, doubled. After You
moves its target next, Quash last; Instruct has its target use its last
move again, through the calling helper, which comes with this batch.

Visible choices:
- After You and Quash on a target that is not using a move: the reference
  succeeds silently; the main games fail.

Batch 15 is built (MOV-262 to MOV-265), as the reference throughout: no
two wikis settle After You and Quash on a target not using a move, nor
failing in a single battle, nor After You on a target moving next anyway,
so each stays the reference's. The turn's actions left are `_rest` of the
battle, played from the front; `battle_order.gd` finds a Pokémon's move
there, plays it next or last, or adds one next. A Pursuit aimed at a
Pokémon switching out is marked as the actions are sorted. Round's allies
follow the slowest first, as the reference's sort does. Instruct queues
an ordinary move, as the reference's: its PP spent, stoppable, so the
calling helper comes with batch 17; a move's history keeps the place it
aimed at (`side`, `position`), and Instruct's mark (`effects/instructed.gd`)
makes Fake Out fail. Its exclusions are the `battle` config's
`calling.instruct_excluded`, with the `charge` and `recharge` flags.

### Batch 16: Counter, Mirror Coat, Metal Burst, Destiny Bond, Focus Punch, Beak Blast, Shell Trap

Answers to the blows taken. Counter returns a physical blow doubled,
Mirror Coat a special one, Metal Burst any blow ×1.5; Destiny Bond takes
the one that knocks its user out. Focus Punch, Beak Blast and Shell Trap
set up before the turn's moves (a phase added after the order is drawn),
then fail if hit (Focus Punch), burn a contact attacker (Beak Blast) or
answer a physical blow (Shell Trap).

Visible choices:
- A blow on the user's doll counts in the reference; not in the main
  games.
- Focus Punch's 19:366 "{pokemon} lost its focus and couldn't move!" is
  unused by the reference; the main games say it, with no "used".

Batch 16 is built (MOV-266 to MOV-269). Counter, Mirror Coat and Metal
Burst read the user's `damage_taken`: the last foe whose move took HP from
it this turn, of the right category, hit back for the HP lost to that
move, as the main games (fandom and Poképédia: the HP the user lost), so a
blow on the doll, which took no HP, makes them fail; the reference's
Ghost and Dark tests stay. Destiny Bond and Beak Blast act once their
holder fainted to a blow through a mark on the move's user
(`effects/after_faint.gd`), the holder's own effects gone with it. The
moves made ready get a `prepare()` on `WgMoveProcedure`, called at the
start of the turn before any action (`prepare()` of `battle_order.gd`),
as fandom and Poképédia say; each gives its mark for the turn
(`effects/prepared.gd`). Focus Punch keeps the reference's "used" then
"But it failed!"; Shell Trap not set off says its own line, no "used".

### Batch 17: Assist, Metronome, Sleep Talk, Nature Power, Me First

Moves that call another, with the calling helper and its tables. Nature
Power calls by the battle's place.

Visible choices:
- Me First copies a status move in the reference; the main games fail.
- Metronome draws from every move of Studio's data in the reference,
  unfinished ones included.
- Nature Power's table differs by generation; the reference's is kept.

Batch 17 is built (MOV-270 to MOV-276). One helper, `call_move()` of
`procedures/calling.gd`, plays every move called, Mirror Move's and
Copycat's too: no PP, nothing stopping it, a target drawn among those it
may reach, foes first, as the reference's; `use_move()` takes a line said
in place of "used" (Metronome's 18:126, Nature Power's 18:127). Its user's
history marks the move called, so Copycat copies what any caller called.
The callers' tables, Copycat's and Instruct's included, moved to
`WgCallingConfig`, the `battle` config's `calling`: `battle_config.gd` had
no room for them. Assist's and Metronome's lists spell `destiny_bond`. The
procedures of this design from batch 17 on go in `more_procedures.gd`, as
`battles.gd` is full. Me First's ×1.5 and its sure hit come from a mark on
its user while the move copied plays (the reference's damage modifier).
The move called keeps its own `usable()` (Fling with no item fails), as
the main games, where the reference skips it for Assist, Sleep Talk and
Nature Power. Rest called while its user sleeps fails: two wikis agree it
heals nothing. Everything else keeps the reference: fandom's pages are
stubs and Bulbapedia is closed, so Poképédia alone says Me First fails on
a status move, lists Sleep Talk's exclusions differently and gives Nature
Power Blizzard in snow.

### Batch 18: Mimic, Sketch, Spite, Grudge

A slot of a move last used changed or drained: Mimic (until it leaves, as
Transform's own moves), Sketch (for good), Spite (4 PP), Grudge (all PP of
the move that knocks its user out).

Visible choices:
- Sketch has no exclusion list in the reference (it can sketch Struggle)
  and doesn't refuse a move already known; the main games refuse both.
- Mimic's PP: the reference's count against the main games' full PP.
- Spite on a move called by another: the reference cuts the first slot's
  PP.

Batch 18 is built (MOV-277 to MOV-280). Mimic keeps the slot it took the
place of on its battler (`mimic()`, `unmimic()` of `battler.gd`), given
back as Transform's moves are, on leaving and fainting; its own PP are
written back. Sketch writes its slot in its Pokémon's own moves too. Two
wikis agree Sketch refuses Chatter and Struggle: `calling.sketch_excluded`
holds them. Everything else keeps the reference: the wikis are silent on
a move already known, Poképédia alone gives Mimic's copy 10 PP, and none
says what Spite does to a move called. Grudge's drain is a mark on
the move's user after the blow, as Destiny Bond's.

### Batch 19: Encore, Torment, Imprison

Refusals on a mental effect, as `disable.gd`. Imprison asks the
prevention of the foes' effects too.

Visible choices:
- Encore ends early when its holder is asleep, frozen or flinched in the
  reference; not in the main games.
- Torment on a Pokémon already tormented: "But it failed!" in the main
  games.

Batch 19 is built (MOV-281 to MOV-283). A move's user is stopped by its
own effects, then by its foes' (`on_move_prevention_foe`, Imprison's):
`prevention()` of `battle_field.gd`. Encore turns its target's move left
this turn into the move encored (`replace_move()` of `battle_order.gd`)
and refuses the others in the menu with the Choice items' words. Its
turns wait while its holder is asleep, frozen or flinched, as the
reference's code reads (it never ends them early). Two wikis agree an
Encore'd Pokémon whose move is disabled struggles: Struggle goes through
Encore. Everything else keeps the reference: the wikis are silent on
Torment used twice, and only Poképédia leaves out Metronome and the
moves calling another from Encore.

### Batch 20: Snatch, Magic Coat

Priority moves for the turn that steal or reflect a move flagged so.
Reflecting a move comes with this batch.

Visible choices:
- Magic Coat reflects silently in the reference; 19:764 "{pokemon}
  bounced the {move} back!" is unused. The main games say it.
- A Mold Breaker user goes past Magic Coat in the reference; not in the
  main games.
- Snatch steals an ally's move too in the reference.

Batch 20 is built (MOV-284, MOV-285). A move flagged `reflectable`
reaching a target whose effects send it back (`on_move_reflection`,
Magic Coat's) is played by that target on its user, as the main games (the reference
has the user play it on itself), once accuracy, immunity and Protect are
tested, as the reference: a miss stays a miss, and a move sent back is
not sent again. Spikes and the other hazards sent back land on their
user's side, as the reference, their layers counted there (`thrower()`).
A `snatchable` move is played by the fastest other Pokémon waiting to
steal it, its user's PP spent and its history kept, the user marked
`snatched` for the turn. The rest keeps the reference: the wikis are
silent on the words, on Mold Breaker and on allies. Thunder Wave on a
Ground holder of Magic Coat is sent back, as the reference tests Ground
at the status, after the reflection.

### Batch 21: Camouflage, Soak, Conversion, Conversion 2, Reflect Type

Types set outright, the added type cleared, 19:899 "{pokemon} transformed
into the {type} type!", through the type setter. Camouflage reads the
battle's place.

Visible choices:
- Each fails in the main games when the result changes nothing (already
  that type); the reference varies.
- Reflect Type tests Arceus and Silvally on its target, with no words.

Batch 21 is built (MOV-286 to MOV-290). Each sets its types through
`retype()` of `battle_field.gd`, which says 19:899; Camouflage reads its
type by the battle's place in `camouflage_types`. Everything keeps the
reference: the wikis are silent on a move changing nothing, and only
Poképédia has Reflect Type fail from a Multitype user. Conversion and
Conversion 2 keep a type added after their user's own, as the reference
sets only the first two.

### Batch 22: Entrainment, Role Play, Skill Swap, Simple Beam, Worry Seed, Power of Alchemy, Receiver

An ability given, copied or swapped, with changing an ability and its
list. Power of Alchemy and Receiver take a fainted ally's.

Visible choices:
- A suppressed receiver stays suppressed in the reference; the main games
  lift Gastro Acid with the change.
- Role Play's and Skill Swap's words: the main games name both
  abilities; the reference's are to be read.

Batch 22 is built (MOV-291 to MOV-294). `can_change()` of
`battle_abilities.gd` tests a change with the reference's lists:
`UNCHANGEABLE` for the receiver, `UNRECEIVABLE` for the giver, and
`KEPT_FROM` by move. `give_ability()` shows both banners, says the words,
then has the new ability come in unless it is the Pokémon's own;
`swap_abilities()` changes both before either comes in. Power of Alchemy
and Receiver are asked as an ally faints, before its effects go. The
wikis are silent on Gastro Acid and on the words, so a suppressed
receiver stays suppressed, Role Play says 19:405 "{pokemon} acquired
{ability}!" and Skill Swap 19:508, as the reference. Worry Seed waking
its target, which two wikis affirm, is the reference's too: Insomnia
comes in and cures.

### Batch 23: Guard Split, Power Split, Speed Swap, Power Trick, Guard Swap, Power Swap, Heart Swap, Psych Up, Topsy-Turvy

Stats averaged or swapped until the Pokémon leaves (a setter on its raw
stats, taken again on leaving), and stages swapped, copied or inverted
(the stage writes come with this batch).

Visible choices:
- Speed Swap says nothing in the reference; the main games say it.
- Psych Up's copied Focus Energy stays the target's in the reference.

Batch 23 is built (MOV-295 to MOV-301). `set_basis()` of `WgBattler`
sets a stat over its Pokémon's till it leaves (`clear_basis()`, from
`revert()` of `battle_transform.gd`); `set_stage()` and
`stage_changes()` of `battle_statuses.gd` are the stage write and test,
`change_stage()` sharing the latter's turn and preventions. Speed Swap
says nothing, as the reference, the wikis silent. Two departures: Baton
Pass passes Power Trick (its mark, `effects/power_trick.gd`), as two
wikis; Psych Up gives its user a Focus Energy of its own, where the
reference hands it its target's, which works for its target alone.

### Batch 24: Charge, Focus Energy, Minimize, Autotomize, Acupressure, Belly Drum, Captivate, Toxic Thread

Effects on the user after its stage (Focus Energy's effect and Minimize's
mark exist already, nothing gives them yet; Autotomize lightens by 100 kg),
and stage moves with their own check: Acupressure (a random stat that can
rise), Belly Drum (half HP), Captivate (opposite gender), Toxic Thread.

Visible choices:
- Belly Drum: the reference raises the stage before the HP is lost and
  then says "won't go higher"; the main games lose the HP first, then say
  "maximized".
- Captivate from a genderless user works in the reference; it fails in the
  main games.
- Charge: the reference keeps it past the first Electric move.

Batch 24 is built (MOV-302 to MOV-307), as the reference throughout,
the wikis silent or alone on each choice: Belly Drum's order and words,
Captivate from a genderless user, Charge's two turns, Acupressure
behind a doll. `set_weight()` of `WgBattler` sets a weight before its
ability till it leaves (`clear_basis()`); `status_works()` of
`battle_statuses.gd` is `give_status()`'s unsaid test, as
`stage_changes()` is `change_stage()`'s.

### Batch 25: Gravity, Trick Room, Wonder Room, Ion Deluge

Field effects with turns, refused or ended when on already (toggling
comes with this batch). Gravity grounds, raises accuracy and refuses the
flagged moves; the engine already reads its grounding. Trick Room reverses
the order; Wonder Room swaps the defences; Ion Deluge turns Normal moves
Electric.

Visible choices:
- Wonder Room in the reference swaps those on the field as it comes; one
  coming in later isn't swapped. The main games swap whoever is there.

Batch 25 is built (MOV-308 to MOV-311), in `procedures/field_rooms.gd`.
Kept as the reference, the wikis silent: a newcomer under Wonder Room
keeps its stats, Gravity and Ion Deluge fail while on, Trick Room orders
only the moves. Three slips mended, each with its Why: Gravity brings a
battler down with its own words (19:1089, not High Jump Kick's); Trick
Room and Wonder Room used again end at once with their words, as Magic
Room; Wonder Room leaves out one that left the field. `on_field()` of
`battle_field.gd` finds a field effect by name.

### Batch 26: Tailwind, Lucky Chant, Mist, Crafty Shield

Side guards: Speed ×2 four turns, no critical hit five turns, no stat
drop five turns (Mist's side effect exists already, from Guard Spec.),
status moves blocked for the turn.

Visible choices:
- Crafty Shield lasts until its holder leaves in the reference; one turn
  in the main games.
- Lucky Chant already on: refused with no words in the reference; "But
  it failed!" in the main games.

Batch 26 is built (MOV-312 to MOV-315), in `procedures/side_guards.gd`.
Kept as the reference, the wikis silent or alone: Lucky Chant on already
fails unsaid; Crafty Shield keeps off every status move but Curse,
Perish Song included. One slip mended, its Why given: Crafty Shield
lasts the turn (the reference's own Feint lifts it with Protect). Feint
lifts Crafty Shield and hits harder after it, as the reference's.

### Batch 27: Healing Wish, Lunar Dance, Wish, Roost, Shore Up, Floral Healing, Purify

Heals that land later on a place (the next one in, the end of the next
turn), and heals with their own share: Roost (Flying lost for the turn),
Shore Up (more in a sandstorm), Floral Healing (more on Grassy Terrain),
Purify (cures, then heals).

Visible choices:
- Healing Wish and Lunar Dance wait for a hurt Pokémon from Gen 8 on; the
  reference heals the next one in, whatever it is.
- Roost's types back undo any other type change of that turn in the
  reference.
- Shore Up is aimed at a neighbour in Studio's data; the main games aim it
  at the user. Proposal: Studio's correction table, as Celebrate's.

Batch 27 is built (MOV-316 to MOV-320), in `procedures/later_heals.gd`,
`procedures/shared_heals.gd` and `procedures/purify.gd`. Kept as the
reference, the wikis silent or alone: Healing Wish and Lunar Dance heal
the next one in whatever its HP. One slip mended, its Why given: Roost
gives back only the Flying type it took, not over a later type change.
Shore Up is on its user by Studio's correction table (Poképédia, and the
fandom wiki's game descriptions). Wish, Healing Wish and Lunar Dance are
effects on a place, as Future Sight, since a fainted user's effects go.

### Batch 28: Stockpile, Spit Up, Swallow, Ingrain, Nightmare, Telekinesis, Miracle Eye, Electrify, Powder

One count for Stockpile, Spit Up and Swallow; battler effects for the
rest (Aqua Ring's and Magnet Rise's patterns, Foresight's for Miracle
Eye).

Visible choices:
- Electrify's effect shares Soak's name in the reference, so a soaked
  target can't be electrified. The engine names them apart.
- Powder in heavy rain or against Magic Guard: the main games spare the
  user; the reference doesn't.

Batch 28 is built (MOV-321 to MOV-327), in `procedures/stockpile.gd` and
a procedure and an effect for each of the others; Miracle Eye in
`procedures/foresight.gd`. Two departures, their Why given: Miracle Eye
ignores the evasion raised, as Foresight; Electrify fails on a target
that has moved (Poképédia and the fandom wiki for both). Electrify's mark
has its own name. Kept as the reference, the wikis silent or alone:
Powder hurts in heavy rain and through Magic Guard; an Iron Ball doesn't
make Telekinesis fail.

### Batch 29: Pain Split, Psycho Shift, Teleport, Beat Up, Memento, Parting Shot, Strength Sap, Gear Up, Magnetic Flux, Flower Shield, Rototiller, Venom Drench

HP or a status moved between user and target; Teleport (a wild battle
fled, a switch else); Beat Up (one hit per able party member); a drop,
then the user faints, leaves or drains; stage changes on the Pokémon
passing a test, failing when none does. This batch may split in two at
build.

Visible choices:
- Pain Split treats a doll's HP as the target's in the reference.
- Rototiller raises nothing: Studio's data has no stage. The main games
  raise Attack and Sp. Atk of grounded Grass types. Proposal: the
  correction table.
- Flower Shield, Gear Up and Magnetic Flux never fail in the reference.
- Teleport's priority: 0 in Studio, -6 in the main games since Gen 8.
- Beat Up: the battle stat in the reference, the species' base Attack in
  the main games.

Batch 29 is built in two parts. The first (MOV-328 to MOV-334): Pain
Split, Psycho Shift, Memento, Strength Sap, Venom Drench, Gear Up,
Magnetic Flux, Flower Shield and Rototiller. Rototiller's stages come
from Studio's correction table (Poképédia and the fandom wiki). Two
slips mended, their Why given: Flower Shield fails with no Grass type,
and Strength Sap sees a target's Contrary. Pain Split leaves its user's
own doll out. Kept as the reference, the wikis silent or alone: Pain
Split counts a target's doll; Gear Up and Magnetic Flux never fail;
Strength Sap drains the Attack after its drop.

The second part (MOV-335 to MOV-337): Teleport, Beat Up and Parting
Shot. Beat Up's blows take their striker's species' base Attack, as the
main games (Poképédia and the fandom wiki). Two slips mended, their Why
given: Beat Up says its effectiveness once, at its last blow; Parting
Shot's user stays only when none of its drops can land, whatever keeps
them off. Kept as the reference, the wikis silent or alone: Teleport at
priority 0, silent when it can't go, not held by its user's roots;
statused Pokémon and an ally trainer's strike with Beat Up; Parting
Shot's user stays when held, and leaves when its move is sent back.

## The abilities

### Batch 30: Desolate Land, Primordial Sea, Delta Stream

Endless weathers: other weathers refused, Water or Fire moves evaporating,
Flying's weaknesses kept off, gone as their holder leaves. The weather
felt comes with this batch.

Visible choices: none beyond the reference.

Batch 30 is built (ABL-078 to ABL-080, WTR-038 to WTR-043), as the
reference throughout: Poképédia alone says only damaging Water moves
evaporate (Bulbapedia and the fandom unreachable), so every Water move
does. The weathers are `hardsun`, `hardrain` and `strong_winds` of
`effects/weather.gd`, which refuses the others (`refusal()`,
`appliable()`), ends one (`end()`) and keeps a move off; the abilities are
`abilities/primal_weather.gd`. The weather felt: `weather_felt()` of
`battle_field.gd` names a primal weather as what it counts as (`sunny`,
`rain`), so every reader counts it; `tell_weather()` tells each effect on
the field its change (`on_weather_change`), from a weather's start and
end, a switch, a faint and an ability changed. A faint now tells the
fainted one's ability after its words (`on_battler_fainted`), and an
ability about to change tells its effects (`on_pre_ability_change`), as
the reference's; strong winds' words come from `on_post_accuracy_check`.

### Batch 31: Dark Aura, Fairy Aura, Aura Break, Victory Star

Abilities that reach every Pokémon or the holder's allies. Allies'
abilities come with this batch.

Visible choices:
- Two holders' auras multiply twice in the reference; once in the main
  games. The reference also reads a holder on the bench.

Batch 31 is built (ABL-081 to ABL-085), as the reference throughout:
Poképédia speaks of the Pokémon on the field and says nothing of two
holders, Bulbapedia and the fandom are unreachable, so each aura asked
multiplies, and Aura Break counts from the bench. Allies' abilities are
`reaches_allies()` of `WgAbilityEffect`, read by `each_effects()` of
`battle_field.gd` after the abilities; Sweet Veil (`status_guard.gd`) and
Aroma Veil reach allies through it, their own loops gone. The auras are
`abilities/aura.gd`, Victory Star `abilities/victory_star.gd`; Fairy
Aura says 19:1204 (*Slips fixed*).

### Batch 32: Battery, Friend Guard, Flower Veil, Queenly Majesty, Dazzling

Abilities that guard or power the allies.

Visible choices:
- Friend Guard guards its holder too in the reference; only its allies in
  the main games.
- Queenly Majesty and Dazzling guard the holder only in the reference; its
  partner too in the main games.

Batch 32 is built (ABL-128 to ABL-131): Friend Guard guards its holder
too and Queenly Majesty only its holder, as the reference, with only
Poképédia to read. Battery strengthens only its allies' special moves:
the reference's test to leave its holder out never holds, a slip. Flower
Veil shows its holder's banner (the reference shows the guarded one's
own ability) and, as the reference, keeps a Grass ally's own move's drop
too.

### Batch 33: Aerilate, Galvanize, Pixilate, Refrigerate, Normalize

A Normal move's type turned (all moves to Normal for Normalize), its power
×1.3 in the reference.

Visible choices:
- ×1.3 in the reference, ×1.2 in the main games since Gen 7.
- The reference boosts a move that kept its type (Weather Ball, Hidden
  Power, Judgment).

Batch 33 is built (ABL-090 to ABL-092), as the reference throughout:
Poképédia gives a lower factor from the seventh generation (and × 1.2 to
Normalize), but Bulbapedia and the fandom are unreachable, so no
departure. The abilities are
`abilities/type_changing.gd` (`on_move_type_change`, and the boost read on
the move's data type); a Normalize holder's Thunder Wave skips the Ground
check of `battle_statuses.gd`, as the reference's.

### Batch 34: Electric Surge, Grassy Surge, Misty Surge, Psychic Surge, Slush Rush, Surge Surfer, Quick Feet

A terrain on coming in (a terrain's start comes with this batch), and
Speed ×2 in hail or on Electric Terrain, ×1.5 with a status.

Visible choices: none beyond the reference.

Batch 34 is built (ABL-086 to ABL-089), as the reference throughout
(Poképédia agrees; Bulbapedia and the fandom unreachable). A terrain's
start is `start()` of `effects/terrain.gd` (with `appliable()`), which the
terrain moves and `abilities/surge.gd` share: its turns, the one on ending
with its words, its own words. Slush Rush is a row of
`weather_speed.gd`; Surge Surfer and Quick Feet are rows of
`stat_boost.gd`.

### Batch 35: Reckless, Pure Power, Fur Coat, Flare Boost, Mega Launcher, Filter, Solid Rock, Prism Armor, Neuroforce, Fluffy, Shadow Shield

Rows in the factor scripts (`power_factor.gd`, `stat_boost.gd`,
`damage_factor.gd`).

Visible choices:
- Prism Armor and Shadow Shield: a Mold Breaker ignores them in the
  reference; not in the main games.
- Fluffy on a contact Fire move: ×0.5 only in the reference; ×1 in the
  main games.
- Reckless boosts Struggle in the reference.

Batch 35 is built (ABL-093 to ABL-101), as the reference throughout:
Poképédia alone is readable (Bulbapedia and the fandom unreachable), so
no visible choice departs. Reckless, Shadow Shield and Fluffy are rows of
`power_factor.gd`; Pure Power, Fur Coat and Flare Boost of
`stat_boost.gd`; Mega Launcher, Neuroforce, Filter, Solid Rock and Prism
Armor of `damage_factor.gd`.

### Batch 36: White Smoke, Full Metal Body, Big Pecks, Competitive, Tangling Hair, Motor Drive, Lightning Rod, Cute Charm, Magnet Pull

One row or name on a built effect: Clear Body's, Keen Eye's, Defiant's,
the blow stages', Sap Sipper's, Poison Point's, Arena Trap's.

Visible choices:
- Lightning Rod draws single-target Electric moves to its holder in the
  main games; the reference's Thunder Wave still paralyses it.
- Cute Charm's love goes past Oblivious and Aroma Veil in the reference.

White Smoke, Full Metal Body, Big Pecks, Competitive, Tangling Hair, Cute
Charm, Magnet Pull, Motor Drive and Lightning Rod are built (ABL-144 to
ABL-152), as the reference's.
Full Metal Body is Clear Body's row but for a mold breaker; Big Pecks
says Defense's 19:204 (slips fixed); Magnet Pull is Shadow Tag's row, as the reference's class, so it keeps
from running too. Gooey and Tangling Hair test the user's Speed silently
(`stage_changes()`): nothing is said when it couldn't fall. Cute Charm
draws before it tests the genders and adds the love past Oblivious and
Aroma Veil, with Attract's Destiny Knot. Motor Drive and Lightning Rod
are Sap Sipper's rows (`on_move_prevention_target`): they take status
moves too, Thunder Wave with them, as Storm Drain already did, the
reference's slip; Lightning Rod and Storm Drain reach allies and draw a
move aimed at one Pokémon, as the reference's, never under Follow Me.

### Batch 37: Tangled Feet, No Guard, Unaware, Serene Grace, Super Luck, Simple, Rock Head, Light Metal, Scrappy, Wonder Guard

One hook each: accuracy, stages ignored, the added effect's chance, the
critical stage, stages doubled, no recoil, half weight, Normal and
Fighting on Ghosts, only super effective blows.

Visible choices:
- No Guard reaches a Pokémon out of reach in the main games, not in the
  reference.
- Unaware: the attacker's raised Attack counts on a critical hit in the
  reference.

Batch 37 is built (ABL-102 to ABL-112), as the reference throughout:
Poképédia alone is readable (Bulbapedia and the fandom unreachable), so
neither visible choice departs. Tangled Feet, Serene Grace and Super Luck
are `abilities/odds.gd`; Simple and Wonder Guard have their own scripts.
No Guard and Unaware are read by id in `battle_formulas.gd` (the chance of
hit, the damage's stages), Scrappy in its `type_factors()` (which now
takes the move's user), Rock Head in `battle_health.gd`'s recoil, Light
Metal in `weight()` of `battler.gd`.

### Batch 38: Stall, Analytic, Parental Bond, Skill Link, Truant, Triage, Dancer, Magic Bounce

The turn's order (last, a move last), the blow count (a second blow ×0.25
or ×0.5, five blows), the move's flow (a turn off, +3 priority to heals,
a dance copied, a move bounced).

Visible choices:
- Parental Bond's second blow: ×0.5 in the reference, ×0.25 in the main
  games since Gen 7.
- Truant toggles on attempts in the reference; on turns in the main games.

Stall, Analytic, Triage, Truant and Skill Link are built (ABL-137 to
ABL-141), as the reference's. A Stall holder's move goes after the others
in its priority, Quick Claw still first, two holders by speed. Analytic
gives ×1.3 power when its holder moves last of the Pokémon standing
(`attack_order`). Triage gives +3 priority to a move flagged `heal`.
Truant loafs every other attempt ("{pokemon} is loafing around!",
19:445), started afresh on a switch: the main games count turns, but with
Poképédia the only readable wiki, the reference stays. Skill Link gives a
multi-hit move the most of `multi_hit_counts`; Double Kick keeps two.
Magic Bounce and Dancer are built (ABL-142, ABL-143), as the
reference's. Magic Bounce sends a move back through Magic Coat's hook
(`on_move_reflection`), its banner shown. Dancer dances a move flagged
`dance` once the action that used it is over (`battle_dancer.gd`),
slowest holder first, no PP spent and nothing kept in its history; an
Assault Vest lets it dance a status one; a danced Petal Dance does not
rampage; a dance is danced even when its user could not move, as the
reference's. Poképédia has a move between two Magic Bounce holders end
on its first target; the reference, and so the engine, sends it back
once, to its user.

Parental Bond is built (ABL-172) in the moves' core: `proceed()` of
`move_procedure.gd` strikes each blow (`_strike()`) as many times as
`blows_of()` of `abilities/parental_bond.gd` says, the procedure's
`struck` and `strikes` telling a procedure which blow it strikes; a
multi-hit procedure sets `strikes_many`. The second blow hits a quarter
as hard, as the main games since Gen 7 (Poképédia, Pokémon Wiki), not
half; a fixed damage in full both times, as the reference's. The moves
of `SECOND_ONLY` do their effect at the second blow only. A recoil
waits for the second blow and comes once for both; Natural Gift uses
its berry up at the first. Slips fixed: a recoil with no second blow
comes at once, not with the next recoil move; Relic Song strikes once
under its own name; the second blow waits for its user standing with
the ability still; Sky Drop and Future Sight strike once; Echoed Voice
still grows.

### Batch 39: Limber, Magma Armor, Poison Heal, Natural Cure, Healer, Bad Dreams, Aftermath, Innards Out, Beast Boost, Soul-Heart

Statuses kept, cured or read, and answers to a faint by a blow.

Visible choices:
- Magic Guard keeps Aftermath, Innards Out and Bad Dreams off in the main
  games; the reference doesn't test it. Fixed in batch 40a.
- Soul-Heart counts any Pokémon fainting in the main games; the reference
  counts its own side's only. Fixed in batch 40a.

Limber, Magma Armor, Poison Heal, Natural Cure, Healer, Bad Dreams,
Aftermath, Innards Out, Beast Boost and Soul-Heart are built (ABL-153 to
ABL-161), as the reference's. Limber and Magma Armor are Immunity's rows;
Poison Heal is asked by the poison's effects (`soothes()`); Beast Boost
reads `basis()` and, with Soul-Heart, tests its stage silently
(`stage_changes()`). Innards Out keeps the HP after the last blow its
holder stood, else as it came in. Magic Guard doesn't keep Aftermath,
Innards Out nor Bad Dreams off; Soul-Heart counts its own side's faints.
Both slips are fixed in batch 40a, each with a Why: Magic Guard keeps
Aftermath, Innards Out and Bad Dreams off; Soul-Heart counts any other
Pokémon fainting, of either side and for any reason, told by the faint
(`on_battler_fainted()`, now asked of every other ability on the field).

### Batch 40: Berserk, Justified, Color Change, Stench, Mummy, Zen Mode, Shields Down, Power Construct, Forecast, Flower Gift

Answers to a blow, and forms by HP or by the weather, through the form
change; `schooling.gd` becomes the base of the forms by HP.

Visible choices:
- Stench rolls a second flinch with Bite in the reference.
- Power Construct's 59:1922 "transformed into its Complete Forme!" is
  unused by the reference. The main games say it.
- Shields Down's Meteor form keeps confusion and flinching off too in the
  reference (every status through the status prevention); the main games
  keep off the major statuses and Yawn. Reference kept: the wikis don't
  settle it.

Berserk, Justified, Color Change, Stench and Mummy are built (ABL-162 to
ABL-166), as the reference's. Berserk and Color Change answer a move's
last blow (`last_blow()`, the blow's `last` flag of `hurt_by_move()`);
Berserk reads its holder's HP before the move's first blow on it, as
Emergency Exit. Color Change goes through `retype()`, Mummy through
`give_ability()` with "{pokemon}'s Ability became Mummy!" (19:463).
Stench draws its flinch beside Bite's own, as the reference's. The two
slips of batch 39 (Magic Guard, Soul-Heart) are fixed here too.

Zen Mode, Shields Down, Power Construct, Forecast and Flower Gift are
built (ABL-167 to ABL-171), as the reference's. `schooling.gd` is the base
of the forms by HP (its `form_wanted()` and `rest_form()` by ability);
`weather_form.gd` holds Forecast and Flower Gift, Flower Gift's factors
reaching its allies. A form the species lacks is form 0. Shields Down is
unsaid (Studio lacks the reference's lines); Power Construct says Studio's
Complete Forme line and keeps its form on a foe's faint, each with a Why.
Shields Down's Meteor form keeps every status off, confusion and
flinching too, as the reference's.

### Batch 41: Defeatist, Rivalry, Slow Start, Wonder Skin, Merciless, Download, Forewarn, Pressure, Shadow Tag, Disguise, Illusion, Stance Change, Harvest, Symbiosis, Pickup

Silent factors, presence on the field, looks that change, and held items
given back, passed or found. This batch splits by theme at build.

Visible choices:
- Pressure costs 2 PP for any move in the reference (Swords Dance too);
  only moves aimed at its holder in the main games.
- Wonder Skin halves a status move's accuracy in the reference; it sets it
  to 50 in the main games.
- Stance Change: Studio's form 0 is Blade, so an Aegislash never set
  enters as Blade in the reference; the main games always enter in
  Shield.
- Shadow Tag keeps a wild battle from being fled in the main games.

Batch 41 is built in four parts. Its silent factors (ABL-113 to ABL-117)
are `abilities/silent_factor.gd`: Defeatist, Rivalry, Slow Start, Wonder
Skin and Merciless, as the reference throughout (Poképédia alone is
readable; Bulbapedia and the fandom unreachable), so Wonder Skin halves
the chance.

Batch 41's presence abilities (ABL-118 to ABL-120) are
`abilities/presence.gd`: Download, Forewarn and Pressure, as the
reference throughout (Poképédia alone is readable; Bulbapedia and the
fandom unreachable). Pressure makes any move of a foe cost 1 PP more
(`pp_cost()`, read where `battle.gd` spends the PP), Download reads one
foe drawn, and Forewarn weighs a move by its power alone.

Batch 41's form abilities (ABL-121 to ABL-123) are `abilities/disguise.gd`
and `abilities/stance_change.gd`, as the reference throughout (Poképédia
alone is readable; Bulbapedia and the fandom unreachable). Disguise keeps
a blow off through a new hook, `blow_prevention()`, asked in
`hurt_by_move()` after the doll: the blow is kept in `battle.blows` as
`kept_off`, so no recoil follows it (`doll_took()`) and its target gets
nothing more of the move (`proceed()`). Stance Change turns as the move is
tried; an Aegislash enters in its own form (Studio's form 0, Blade).

Batch 41's item abilities (ABL-124 to ABL-126) are `abilities/harvest.gd`,
`abilities/symbiosis.gd` and Pickup in `battle_items.gd` (`pick_up()`, as
a battle is won, its tables in `pickup_items.gd` or the `battle` config's
`pickup_items`), as the reference throughout (Poképédia alone is
readable; Bulbapedia and the fandom unreachable). Harvest reads the item
used up (batch 13) and asks the grown berry's own check
(`harvested()` of `WgItemEffect`), which waits for what the berry is for:
the reference eats a grown Persim or Leppa Berry at once, a slip.
Symbiosis reaches allies (batch 31).

Shadow Tag (ABL-132) is `abilities/shadow_tag.gd`: it keeps a foe from
switching out, as the reference, and from running away too, as Arena Trap
(RCT-035), through the same `escape_refusal()`; a Ghost and a foe holding
Shadow Tag get away, as the reference.

Illusion (ABL-133 to ABL-136) is `battle_illusion.gd`, as the reference
but where noted: `illusion` of `battler.gd` is a look apart from
Transform's (`shown_like()`: name, gender, picture, cry, ball), so its
types and stats stay its own. It is taken as its holder is sent out, a
`form` event before the words, and the bar reads each look's name and
gender. It wears off as a move of another hurts it (`after_blow()`), as
it leaves (`revert()`), and as its ability changes (`change_ability()`).
A Transform copies the illusion's look.

## Order

The batches are numbered in a suggested order: those with a shared tool
first, then those that use it. Batches 1 and 2 need no tool. A game's
needs may change the order, as long as a tool's first batch comes before
the batches that use it.
