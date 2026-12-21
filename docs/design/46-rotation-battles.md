# Feature 46 — Rotation battles

The owner asked for rotation battles. **The reference has no such format.**
Its battles are single, double, triple or a horde (a trainer's `vs_type`
1, 2 or 3; a wild group's `simple`, `double`, `triple` or `horde`), and a
Studio project cannot ask for anything else. So everything the engine does
here comes from the main games that have the format, Black and White and
Black 2 and White 2 (the fifth generation), as the wikis describe them.
The owner's rule of 2026-12-15 applies: a rule two of the three wikis
(Bulbapedia, Poképédia, the fandom wiki) state without contradiction is
built without asking; where they are silent or disagree, this note says so,
and a gesture the player sees goes to *Questions*.

Sources, read on 2026-12-20, cited as:
- **[B]** Bulbapedia: *Rotation Battle*, *Pokémon battle* (its Rotation
  Battle section), *Priority*, *Party*, *Options*, and the moves' and
  abilities' pages named where they are used;
- **[F]** the fandom wiki: *Rotation Battle*;
- **[P]** Poképédia: *Combat Rotatif* (a short page: its principle and its
  places only).

The engine already has the single battle, the double, the triple with its
Shift, and the horde (spec `battles.md`, BTL-081 to BTL-092, BTL-128 to
BTL-132). A rotation battle builds on the single battle: one Pokémon of
each side fights; the two others stand beside it, out of their balls, and
play no part until they are rotated to the front.

## What the reference does

Nothing. No format, no choice, no screen, no AI. Its only trace is four
lines of Studio's battle texts, which it never reads: 18:39 and 18:40
"[TRNAME]'s Pokémon rotated to the left!", 18:41 and 18:42 "…to the
right!", each pair the same words in all seven languages. The engine uses
them (*Texts*).

## What the main games do

| Rule | Sources |
|---|---|
| Each trainer has three to six Pokémon; its first three able come out, one at a time fighting. | [B], [F], [P] |
| The first able stands at the front (the primary position), the second counterclockwise from it, the third clockwise. | [B], [F] |
| Rotating turns the platform a third of the way round, either way, bringing another of the three to the front. | [B] (*Black and White Versions*), [F] |
| Rotating is a free action: the Pokémon rotated in uses a move the same turn. Both trainers may rotate. | [B], [F] |
| A rotation has priority +6: it comes with the switches, items and escapes, before every move. | [B] (*Rotation Battle*, *Priority*), [F] |
| Rotating is not switching: confusion, bad poison's count and ability counters (Slow Start) are kept. | [B], [F] |
| Pursuit does not hit a Pokémon rotating out. | [B], [F] |
| Shadow Tag and Arena Trap do not stop a rotation. | [B]; [F]: every effect that prevents recalling. |
| Rotating does not trigger the abilities of a switch, such as Natural Cure. | [B], [F] |
| Only the front Pokémon plays any part. A move or ability on several reaches only the opponent's front one; Flower Gift works only at the front. | [B], [F] |
| A Pokémon at the back takes no status damage. | [B]; [F]: only the front is affected by moves, abilities and status; [P]: the two at the back take no damage. |
| The battle style is always Set: no switch is offered when a foe faints. | [B] (*Party*, *Options*) |
| Struggle: the moves show with Struggle over them, and the player may still rotate instead. | [B] (*Struggle*) only |
| A Pokémon recharging (Hyper Beam) loses its turn before it could rotate. | [B] (*Recharge*) only |
| Fake Out works on the first turn a Pokémon is rotated in; being out at the back does not count. | [B] (*Fake Out*) only |
| Sky Drop: a target rotated out on the second turn is dropped, unhurt; the one rotated in still attacks. | [B] (*Sky Drop*) only |
| Ally Switch fails. | [B] (*Ally Switch*) only |
| Perish Song: a Pokémon rotated out keeps its count, which does not go down until it is back at the front. | [B] (*Perish Song*) only |
| Metronome calling Acupressure always targets its user. | [B] (*Metronome*) only |
| Primal Reversion only for one sent out at the front, never on a rotation; Desolate Land, Primordial Sea and Delta Stream neither at the back nor on a rotation, and their weather ends once their user is rotated out (sixth generation). | [B] only |
| Rotation battles are fought against trainers only; there is none in the wild. | [B], [F] (their lists of places) |
| Fifth generation: on the player's side, the HP bar and the HP in figures are not shown at once (Start toggles them). Sixth: the statuses stand side by side, each with both. | [B] only |

The wikis are silent on: which word ("left" or "right") goes with which
turn; what happens when the front Pokémon faints; whether an ability that
acts on coming in (Intimidate) acts for one at the back as the battle
starts, or on a rotation; whether the turns at the back count for Slow
Start; experience; the AI. None contradicts another.

## What the engine does

### The ring

A rotation battle is a single battle (`places()` 1) with a ring of three
places for each side: the front, its left and its right, each seen from its
own trainer (counterclockwise from the front is the trainer's left [B]).

- The front is `position` 0, on the field as in any single battle.
- The two others are **out but not on the field**: `on_field()` false,
  and a new `WgBattler.ring` says where they stand (`left`, `right`; empty
  for the front or a Pokémon in its ball). So everything that reads the
  field (`fighting()`, `foes_of()`, `allies_of()`, the end of turn's effects,
  the weather, a spread move, an ally's ability) ignores them without a
  test of its own: *only the front plays any part* [B][F] comes for free.
- A Pokémon at the back is not on the bench either: `bench()` and
  `first_able()` of `battle_trainer.gd` skip it, so a switch, a
  replacement, Roar or U-turn never brings it out of a ball it is not in.
  It still fights for the side: the battle is lost only once it fell too.
- Nothing of its own counts down at the back: `count_down()` skips it
  (Perish Song's count [B], a Taunt's or an Encore's turns). Its stages,
  its effects, its status and toxic's count stay as they were.

Why this and not a triple with one active place: a triple reaches every
place next to its user and spreads moves over three; every reader of the
field (40 calls of `on_field()`, every `fighting()`) would need a "but not
in a rotation" test. With the ring, the readers that change are those that
read "not on the field" as "in its ball": `bench()`, `first_able()`,
`replace()`, `_switch()`, `_first_able()` and `asks_switch()` of the logic,
the party screen's refusal (`battle_screen_party.gd`); and `count_down()`.
The logic's pull request lists each call it checked. On the screen,
`slot()` keeps a position to `places() - 1` and the triple's places are
read only for three places: the ring's drawing takes its own path to them
(*The screen*).

`WgBattle.ring(side)` gives the side's three as `[front, left, right]`,
null where none stands. Rotating turns them, as a wheel: from `[F, L, R]`,
bringing `L` to the front gives `[L, R, F]`; bringing `R` gives `[R, F, L]`.
The three move; two never swap alone.

### Starting

- **A trainer**: `WgTrainer.rotation` (new, false): it fights in rotation,
  alone; `double` and `triple` are then unread. `start_trainer()` reads it,
  as it reads `double` and `triple`.
- **One battle in rotation**: `start_trainer(id, {"rotation": true})`, and
  the event command `WgEventTrainerBattle`'s new `rotation` field, fight
  that trainer in rotation this once, whatever its own flag. The main games
  fight the same trainer in a triple in one version and in rotation in the
  other [B]; and a game made from a Studio project, whose trainers have no
  such field, starts one from its script with the option. No Studio field
  and no Studio command: Studio has neither.
- **Alone only**: rotation is one trainer against the player. With `with`,
  `third`, `ally` or `second_ally` given, `rotation` is unread, said once
  in the log.
- **No wild rotation battle**: `start_wild()` never makes one [B][F].
- `WgBattleSetup.rotation` (new) is what the battle reads; a battle built
  in code sets it, as `triple`.

As the battle starts, the first three able of each side come out together
[B][F][P]: the first at the front, the second at its left, the third at its
right, in party order (`_send_first()`), each seen in the Pokédex as it
comes. The words are the triple's: "{title} {name} sent out {pokemon},
{other}, and {third}!", "Go! {pokemon}, {other}, and {third}!". With fewer
than three able, the places from the right stay empty.

Only the front one comes onto the field: its entry effects act
(`_BattleField.start()`, Spikes have none at the start), as a single
battle's lead. The two at the back come in nothing: their abilities on
entering do not act (*Questions* Q3).

### Rotating: the choice, its cost, its order

- **A field of the move choice**, as `mega`: `WgBattleChoice.rotate`,
  `left` or `right` (empty: none). The move chosen (`move`) is then a move
  of the Pokémon that comes to the front, and it uses it this turn [B][F].
  A rotation with an item, a switch or Run does not exist: the main games
  offer it on the moves (the Struggle note [B]). A Mega Evolution asked with a
  rotation is left out: the fifth generation has none, and the one coming
  is not on the field when the Mega Evolutions are weighed.
- **Who may**: `WgBattle.can_rotate(battler, way)`: a rotation battle, the
  front Pokémon choosing, a Pokémon standing at the back that way, alive.
  Nothing holds it in: no trap, no Mean Look, no Ingrain, no Shadow Tag
  [B][F]. A front Pokémon whose move an effect forces (recharging [B], a
  two-turn move's second turn, Outrage) does not choose, so does not
  rotate.
- **Order**: a rotation is an action of its own in the turn, made from the
  choice, in the switches' bracket (`BRACKETS` 0), before items, Mega
  Evolutions and moves [B][F]; two rotations, and a rotation against a
  switch, by speed, a tie drawn, as two switches. The move follows in its
  own bracket, by its priority and the speed of the Pokémon now at the
  front.
- **What it does**: the side's three turn (*The ring*), "{trainer}'s
  Pokémon rotated to the left!" or "…to the right!" (*Texts*), a `rotate`
  event for the screen. Neither `_recall()` nor `_send_out()`: no stage, no
  effect, no type added, no transformation lost; no entry ability, no
  hazard, no Pursuit [B][F]; no Natural Cure, no Regenerator [B][F]; no
  Baton Pass. `came_out` is kept (Slow Start reads it [B][F]); those at
  the back come out with the front, `came_out` 0. A new
  `WgBattler.rotated_in` holds the turn of its first move since it last
  rotated to the front (the next turn for one rotated in by itself at a
  turn's end), read by Fake Out [B] (`first_turn_out()`). Bulbapedia's "the first turn the Pokémon is rotated in" is
  read as *each time* it comes to the front, as a switch in gives Fake Out
  back; the other reading (only the first time in the battle) is possible,
  Bulbapedia alone says it. First Impression and Mat Block follow by the
  engine's deduction, no wiki says it.
- **Pursuit** ([B] only, *Priority*): a Pokémon rotating in and using Pursuit on
  a foe that switches out rotates first, then strikes, before that switch.
  So a Pursuit that goes first (`pursuing`) puts its own side's rotation
  before it; a Pursuit at a Pokémon that only rotates out is a plain move
  on the front (it never "pursues" a rotation [B][F]).
- **A foe's rotation and the player's aim**: a move aims at a side's front,
  whoever stands there when it is used: rotations come before moves, so
  a move chosen against one Pokémon hits the one rotated in [B][F].
- **The player's front fainted, a reserve standing**: see *Fainting*.

### The front and the two at the back

What changes, effect by effect (each one the PR *Abilities and effects*
proves with its test):

| Effect | In a rotation battle | Sources |
|---|---|---|
| A move on several (Surf, Earthquake, Growl) | reaches the opponent's front only; never the user's own back | [B][F] |
| A move on an ally (Helping Hand, Aromatic Mist, Hold Hands, Coaching) | no ally on the field: fails as in a single battle | [B] for Ally Switch; the rest follow |
| Ally Switch | fails | [B] |
| Metronome → Acupressure | its user | [B] |
| Status damage, Leech Seed, a trap's damage, the weather's, Nightmare, Curse | none at the back | [B][F][P] for status; the rest by *only the front plays* |
| Perish Song | the count stays, paused at the back | [B] |
| Confusion, bad poison's count, Slow Start | kept through a rotation | [B][F] |
| Slow Start's turns | count from `came_out`, so turns at the back count | wikis silent |
| Fake Out, First Impression, Mat Block | work on the first turn rotated in | [B] for Fake Out |
| Sky Drop | its target rotated out on the second turn is let go, unhurt, and the one rotated in acts; its user, forced to its second turn, never chooses a rotation | [B] for the target |
| Pursuit | never on a rotation | [B][F] |
| Shadow Tag, Arena Trap, Magnet Pull, Mean Look, Block, Spider Web, Wrap's kind, Ingrain, Fairy Lock | never stop a rotation | [B] for the abilities; [F] for every effect that prevents recalling |
| Natural Cure, Regenerator | not on a rotation | [B][F] for Natural Cure |
| Intimidate, Drizzle, Pressure's words, Trace, Download, Frisk, Anticipation… (on entering) | only on coming to the front by a send-out (the battle's start, a switch, a replacement), never at the back, never on a rotation | Q3 |
| Primal Reversion, Desolate Land, Primordial Sea, Delta Stream | as above; their weather ends once their user is rotated out | [B] |
| A weather or terrain from an ability (Drizzle) | stays when its user rotates out, as when it switches out | wikis silent; as a switch |
| Flower Gift, Plus, Minus, Friend Guard, Telepathy, Healer, Receiver | no ally on the field: never | [B] for Flower Gift |
| Flower Gift's and Forecast's form | taken on rotating in, its banner then the form, as the weather changing: a state, not an effect of coming in | wikis silent; the owner's choice |
| Infatuation, Wrap, Mean Look, Leech Seed tied to another Pokémon | end as when that one leaves the field, by each effect's own test of `on_field()`; infatuation stays over when that one comes back; Leech Seed drains to the one at the seeder's place | wikis silent |
| Choice items' lock, Encore, Torment, Disable | kept through a rotation, their turns paused at the back; the move they refuse is refused as the rotation bringing it in is chosen | wikis silent; *rotating is not switching* |
| Wish, Future Sight, Doom Desire | strike the place, so the front at that turn | as the engine's places |
| Roar, Whirlwind, Dragon Tail, Circle Throw; U-turn, Volt Switch, Parting Shot, Baton Pass, Emergency Exit, Eject Button, Red Card | bring one from the bench (in its ball); with none, as a single battle with none | wikis silent; the ring is not the bench |
| Heal Bell, Aromatherapy | cure the whole party, the back too | as the main games' party |
| An item from the bag | on any of the party, the back too | as the triple's |
| Experience | the engine's rule (BTL-062): a whole share to those that fought the foe this turn (at the front: `last_battle_turn`), the bench's share to the others, those at the back with them; "only those that met the foe" (`hard_experience`) counts a Pokémon once it stood at the front against it | wikis silent; the engine's own rule |

### Switching, fainting, the end

- **POKÉMON** switches the front with one of the bench, as in a single
  battle, and takes the turn. The party screen refuses the two at the back:
  "{pokemon} is already in battle!", as a triple's.
- **Fainting at the front** (Q4, chosen by the owner): at the end of the
  turn, the side's fainted front is replaced from the bench, as in a
  single battle: the player chooses one on the party screen, a trainer's
  AI weighs them (`replacement()`); it is sent out at the front, those at
  the back staying there. With the bench empty, the fallen one's place
  stays empty: at the turn's end, the one at the back on the left, else
  the one on the right, rotates in by itself, its words said, so no turn
  starts without a Pokémon at the front; the player may rotate the other
  one in on the next turn. With no one left, the side has lost.
- **Fainting at the back** cannot happen by a move; an item or Heal Bell
  never hurts.
- **The end**: lost once the side has no Pokémon able, the back included;
  the trainer's money as a single battle's (its last Pokémon's level).
- **No switch offered** when the trainer's Pokémon faints [B]: the
  `battle_style` option is read as Set.

### The AI

The main games' AI is not described anywhere (Q6). The engine's: an AI
level that may switch (`can(battle, "switch")`) may rotate. It weighs the
moves of each of its three as if that one stood at the front, against the
player's front, with the weights it gives today; the heaviest wins, the
front's on a tie, so a rotation needs a better move. A level that may not
switch never rotates. A battle's script may still choose a rotation for a
foe (`WgBattleScript.choice_of()`).

### The screen

Neither the reference nor Studio draws a rotation battle: every place below
is the engine's, chosen by the owner (Q5). It reuses the triple's, already
placed as the reference's and already drawn in both looks:

- **Places**: each side's three stand at the triple's three places
  (`triple_anchors`), the front in the middle, its left and right at the
  ends, each side as its trainer sees it (the foe's left on the screen's
  right). Those at the back are drawn darker by one setting,
  `rotation_back_tint` (grey 60 %), which tints their pictures and their
  bars alike: the owner will judge it in play and change one value.
- **Bars**: the triple's three bars a side (`triple_bars`, the engine's
  compact bars, Studio's `_3v3` pictures), each at its Pokémon's place; the
  front's as ever, those at the back by the same `rotation_back_tint`.
- **A rotation**, after its words: the three pictures slide to their new
  places along the ring, 0.3 s, their bars with them; no ball, no cry.
- **Choosing**: the moves box shows, above the four moves, the names of the
  three in a row: the left one, the front one, the right one, the one whose
  moves are shown marked. Left from the moves' left column, right from
  their right column, go to the next one in the row (round); the pointer
  clicks a name (BTL-146's rule). A move chosen from another's moves is a
  rotation with that move. Cancel goes back to the menu, the front's moves
  next time. With no PP left to one, its moves still show and any of them
  confirmed uses Struggle; the others may still be chosen [B].
- **The two looks**: the engine's draws the names as its target labels do;
  Studio's uses the triple's target bars (`battle/target_bar_*_3v3`), the
  shown one's icon lit, the others' as a target out of reach, no
  efficiency, in a row from (3, 48) between the foes' bars and the moves
  (the triple's own rows lie under them). No new picture in either. The
  screen asks `_show_ring()`, which each look draws its way.
- The description key (X) works on the moves shown; the box goes between
  messages as a triple's, the player's bars under it, so the bars key (Y)
  works as a triple's. The Mega button shows only over the front's moves:
  the logic leaves out a Mega Evolution asked with a rotation.
- On the screen the front keeps its side's first slot (the code's
  fallbacks read it), drawn at the triple's middle place; the two at the
  back take the second and third slots, drawn at the ends.
- **How a rotation is chosen is one helper** (Q2), the only code that knows
  it: `battle_screen_rotation_choice.gd`, which the moves box and the menu
  ask. Today it puts the names above the moves (A). The owner may try the
  rotation on the menu before FIGHT (C): that changes this one file, with
  the logic (`WgBattleChoice.rotate`) and everything else as they are.

The battle screen is at 968 lines: the rotation's drawing goes in a helper
of its own (`battle_screen_rotation.gd`), as the Shift's swap
(`battle_screen_swap.gd`). The animations session's design (47) may change
how pictures move; the rotation's slide is a `rotate` event the screen
plays, so it can be redrawn there.

### Texts

New engine keys, with no words in the engine (the sample's `.po` gives
them):
- `wg.battle.rotate.left` and `wg.battle.rotate.right`, `{trainer}`: the
  player's name for the player's side, the trainer's for a foe's.

In a Studio project, `studio_battle_words.gd` maps them to 18:39 and
18:41. The second line of each pair (18:40, 18:42) has the same words in
every language; the engine reads the first. The trainer's words starting
the battle, the replacement's and the refusal's are existing keys.

## Questions

Gestures the player sees that no source settles. Each has a
recommendation. Chosen by the owner, 20/12: the answer after each.

- **Q1. Which word goes with which turn?** From `[F, L, R]`, bringing the
  right one forward turns the platform so the front goes left. The French
  line says the trainer "sends its Pokémon to the left" and the German one
  that the Pokémon "are turned to the left": both name where the front
  goes. *Recommended: the word names where the front goes: the right one
  brought forward is "rotated to the left", the left one "to the right".*
  The other reading: the word names the side the new front came from.
  Chosen by the owner, 20/12: the recommendation.
- **Q2. How does the player rotate?** The main games choose it on the
  moves (Bulbapedia's Struggle note), with a touch screen. *Recommended:
  the three names above the moves; left and right past the moves' edge go
  to the next one; a click on a name; a move chosen is that one's move
  with a rotation (The screen).* Other ways: two keys of their own (the
  PC's L and R) (B), or a rotation chosen on the menu before FIGHT (C).
  Chosen by the owner, 20/12: A, the names above the moves; C may be tried
  in play, so the way of choosing stays in one helper that alone changes
  (The screen).
- **Q3. Abilities on entering (Intimidate, Drizzle, Trace…) for those at
  the back.** The wikis only speak of the sixth generation's primal
  weathers and Primal Reversion, which act only for one sent out at the
  front, never on a rotation. *Recommended: the same for every ability on
  entering: only the front's, at the battle's start or when sent out; none
  at the back, none on a rotation.* The other way: each of the three's on
  coming to the front for the first time. Chosen by the owner, 20/12: the
  recommendation.
- **Q4. The front fainted.** No wiki says: Bulbapedia's *Rotation
  Battle*, *Pokémon battle*, *Party*, *Fainting*, *Help System*, the
  in-game explanations of the format (*Charles*, *Morgan/Quotes*) and its
  talk page, the fandom wiki's and Poképédia's pages say nothing of what
  comes after the front faints (read 2026-12-20; the searches "Rotation
  Battle" with faint, replace, rotated found nothing more). Two sources
  that are not wikis point one way: a PokéBase answer on *Black and White*
  and *Black 2 and White 2* (pokemondb.net/pokebase/112629) says the
  Pokémon chosen takes the fainted one's place when several faint at once
  in a triple or rotation battle; NamuWiki's battle rules say that with
  four Pokémon, three on the field, one fainted can no longer be replaced
  once the fourth is out: the replacement comes from the party, at the
  fallen one's place. Chosen by the owner, 20/12: one of the bench is sent
  out at the front, those at the back staying there; with the bench
  empty, the place stays empty and the player goes on with the two left,
  rotating one in. How that first one comes to the front was left to the
  engine: it rotates in by itself at the turn's end, the left one first,
  the simplest way that never starts a turn with no Pokémon at the front
  (`fill_fronts()` of `battle_rotation.gd`; who may replace,
  `replacements()`).
- **Q5. The screen.** *Recommended: the triple's places and bars, the front
  in the middle, the back darker, a 0.3 s slide (The screen).* Other ways:
  the front at a single battle's place with the two at the back smaller
  behind it; bars for the front only, as a single battle. Chosen by the
  owner, 20/12: the triple's places; the bars of those at the back darker
  too, by the same single setting, to be judged in play.
- **Q6. The foe's AI.** *Recommended: the levels that may switch may
  rotate, to a better move only; the others never rotate.* Other ways:
  every level rotates; or no AI rotates but to replace a fainted front.
  Chosen by the owner, 20/12: the recommendation.

## How it reads and keeps its resources

Nothing new to read: no picture, no sound, no file. The ring is three
fields of the battlers, made as the battle starts and gone with it. The
screen's places, bars and target pictures are the triple's, already in the
scene and, in Studio's look, read as the triple reads them when the screen
opens.

## Settings

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `WgTrainer.rotation` | false | false: Studio has no such field | false: Mirage has no rotation battle |
| `start_trainer()`'s `rotation`, the command's `rotation` | false | a script may set it | unused |
| `WgBattleSetup.rotation` | false | as the trainer's or the option | false |
| screen `rotation_back_tint` | grey 60 % | the same | the same |

## Tests

- `tests/battle/rotation_battle_test.gd`: the ring as the battle starts
  (three, two, one able); the words; a rotation each way and the ring
  turned; the move used by the one rotated in, the same turn; rotations and
  switches by speed before every move; a foe's rotation taking the player's
  move; nothing held in (Mean Look, Shadow Tag, Ingrain); a forced move
  (recharge) without a rotation; stages, confusion and toxic kept; Perish
  Song paused; status damage none at the back; the bench without the back
  (switch, Roar, U-turn); the party screen's refusal; a fainted front
  replaced from the bench, else the back's left one rotating in by
  itself; the end with the back still able;
  experience shared as the engine's rule, those at the back with the
  bench.
- `tests/battle/rotation_effects_test.gd`: each row of the effects table.
- `tests/battle/rotation_ai_test.gd`: a level that switches rotates to a
  better move, never on a tie; a lower level never; its replacement.
- `tests/battle/rotation_screen_test.gd` (engine's look) and
  `tests/studio/rotation_look_test.gd` (Studio's): the six places and bars,
  the back darker, the slide, the names above the moves, the keys and the
  pointer, Struggle.
- `tests/studio/rotation_words_test.gd`: the keys are Studio's 18:39 and
  18:41.
- `tests/battle/trainer_battle_test.gd` and
  `tests/battle/trainer_event_test.gd`: the trainer's flag, the option, the
  command's field; unread beside another trainer.

Each pull request runs its mutations (all caught, a no-op missed), the
whole suite, gdlint and gdformat.

## Pull requests

Each brings its spec (`docs/spec/battles.md`, a new *Rotation battles*
part, its ids in the range the coordinator gives; `trainers.md`, `event-scripts.md` and
`studio-screens.md` where they change), its tests, a mutation run and its
wiki pages; where texts change, a sample branch with the words.

1. **This design.**
2. **The logic**: the ring, `rotation` on the trainer, the setup, the
   option and the command; the start; `WgBattleChoice.rotate`,
   `can_rotate()`, `ring()`, the order and the words; the bench, the
   counts at the back, the switch's refusal, the fainted front, the end,
   the experience. In a file of its own (`battle_rotation.gd`): `battle.gd`
   is at 995 lines of 1000. Studio's words (`studio_battle_words.gd`).
   Wiki: *Add a trainer* (the flag, the option), *Event commands*, *Drive
   a battle in code*. Sample branch: the two keys' words.
3. **Abilities and effects**: the table's rows, `rotated_in`, Sky Drop,
   the abilities on entering, the primal weathers, Struggle with a
   rotation. Wiki: *Drive a battle in code* (what a rotation keeps).
4. **The AI**: rotating and replacing. Wiki: *Add a trainer* (its level).
5. **The screen, the engine's look**: places, bars, the slide, the names
   above the moves, keys and pointer. `battle_screen_rotation.gd`. Wiki:
   *Tune battles* (`rotation_back_tint`).
6. **The screen, Studio's look**: the same with the triple's pictures.
   Wiki: *Studio: Draw screens as Studio*.

7. **The sample's trainer**: a sample branch (no pull request), its
   trainer, its script and its `play.gd` scenario, announced as ever.

Before the logic: `battle.gd` (995 lines of 1000) and `battles.gd`
(1000) are cut first, each in its own pull request, as the battle review's
lots 8 and 10 plan (`battle_end.gd`; the background and the weather out of
`battles.gd`); the screen's PRs come after `battle_screen.gd` (968) is cut
(lot 11). The logic also meets lot 3 (`battle_order.gd`), lot 6
(`battle_targets.gd`), lot 8 (`battle_setup.gd`) and the Shift's order:
the coordinator sequences them, and gives the BTL ids a range, which lots
8, 9 and 11 also take.

The screen's PRs touch the battle screen only through the rotation's
helpers and the moves box; anything further is said to the coordinator
first.

## The sample

Studio's sample project has no rotation battle and a Studio trainer cannot
ask for one. Chosen 20/12: the sample gets a trainer of its own who fights
in rotation, started by a script with `start_trainer()`'s `rotation`
option, to play the format and for the judges (a `play.gd` scenario). Its
branch also brings the two keys' words.

## Not here

- **Wild rotation battles**: none in the main games [B][F].
- **Rotation beside an ally or against two trainers**: none in the main
  games; the main games' link and facility battles are one against one.
- **The fifth generation's HP toggle** (Start switching the bar and the
  figures [B]): the engine's compact bars already show no figures; Studio's
  look shows its bars as the triple's.
- **A Studio field or command**: Studio has neither; a Studio game starts a
  rotation battle from a script with `start_trainer()`'s option.
