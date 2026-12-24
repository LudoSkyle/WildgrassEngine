# Feature 54 — One setting for a generation's rules

A game says "Generation 7", and its battles, catches, experience and eggs
follow that generation's rules. Left empty, nothing changes. Approved on
2026-12-24; the first part of the work is
built. What is left is in `docs/design/54-generation.md`.

## Today

The reference has no such setting: one set of rules, a few story switches
(the scaled experience, the strict sharing) and two constants in its scripts
(the ninth generation's Battle Bond, off; the eighth's guards against
Intimidate, on). The engine follows it, except where the main games say
otherwise. The result is **a mix**: critical hits
and confusion of the seventh generation, burns and paralysis of the sixth,
terrains of the eighth, poison on the map of the fourth, hail from Snow
Warning. An empty setting keeps exactly that mix.

## The setting

A config of its own, `rules` (`config/rules.tres` or `.json`): it reaches
battles, the party, wild encounters and the day care, so it belongs to none
of them.

| Field | Default | |
|---|---|---|
| `generation` | 0 | 4 to 9; 0: the engine's own rules. Another number: a warning, and 0 |
| `keep` | empty | fields that stay the engine's, as `battle.critical_factor` |
| the *new* rules below | today's values | one field each |

- **One table** holds the values: config, field, then the value from each
  generation on. No rule asks "which generation?" in the code: it reads its
  field, as today.
- **The order**, for each field: the engine's default, the generation's
  value, what a Studio project gives, then the game's own file. **The last
  one wins**, so a field the game sets always beats the generation.
- **One case needs `keep`.** Godot does not write in a `.tres` a field left
  at its default. A Generation 5 game that wants critical hits at ×1.5, the
  engine's default, cannot say so there: it lists the field in `keep`. A
  `.json` has no such limit.
- **A rule fixed in the code becomes a field of `rules`**, the day care's too,
  its default being today's value. Not of `battle`: its file is already over
  the 800 lines the CI warns at.
- The setting is read once, as the game starts, like every config. It is
  not saved, and does not change during a game.

**Within a generation, its last main pair decides**: HeartGold and SoulSilver,
Black 2 and White 2, Omega Ruby and Alpha Sapphire, Ultra Sun and Ultra Moon,
Sword and Shield, Scarlet and Violet.

## The rules

A line that says nothing of a generation (no Terrain in the fourth, no
hidden ability either) keeps the engine's value there: a game may still have
the item, the move or the ability.

"≤6" means from the fourth to the sixth. **Where**: `field`, a config has it
already; *new*, fixed in the code today. **?**: fewer than two wikis agree
(see "Doubtful").

### Statuses and battle

| Rule | Today | By generation | Where |
|---|---|---|---|
| Critical hit's chance, by stage | 1/24, 1/8, 1/2, always | ≤5: 1/16, 1/8, 1/4, 1/3, 1/2 · 6: 1/16, 1/8, 1/2, always · 7+: today's | `critical_rates` |
| Critical hit's damage | ×1.5 | ≤5: ×2 · 6+: ×1.5 | `critical_factor` |
| Paralysis: Speed | ×0.25 | ≤6: ×0.25 · 7+: ×0.5 | `paralysis_speed` |
| Paralysis: Electric types | immune | ≤5: not · 6+: immune | *new* |
| Burn, each turn | 1/8 | ≤6: 1/8 · 7+: 1/16 | `burn_fraction` |
| Sleep | 1 to 3 turns | 4: 1 to 4 · 5+: 1 to 3 | `sleep_min`, `sleep_max` |
| Confusion: hurts itself | 33 % | ≤6: 50 % · 7+: 33 % | `confusion_chance` |
| Moves of 2 to 5 blows | 35, 35, 15, 15 % | 4: 37.5, 37.5, 12.5, 12.5 % · 5+: today's | `multi_hit_counts` |
| Bind and its kind: each turn | 1/8 | ≤5: 1/16 · 6+: 1/8 | `bind_part` |
| … with a Binding Band | 1/6 | 5: 1/8 · 6+: 1/6 | `binding_band_part` |
| … turns | 4 or 5 | 4: 2 to 5 · 5+: 4 or 5 | `bind_turns` |
| … with a Grip Claw | 7 | 4: 5 · 5+: 7 | `grip_claw_turns` |
| Terrains (Electric, Grassy, Psychic) | ×1.3 | ≤7: ×1.5 · 8+: ×1.3 | `terrain_boost` |
| King's Shield, on contact | Attack −1 | ≤7: −2 · 8+: −1 | `kings_shield_attack` |
| Weather from an ability | 5 turns | ≤5: no end · 6+: 5 turns | *new* |
| Powder moves on Grass types | no effect | ≤5: effect · 6+: none | *new* |
| Ghost types held in (Mean Look…) | never | ≤5: held · 6+: never | *new* |
| Gems | ×1.3 | 5: ×1.5 · 6+: ×1.3 | *new* |
| Soul Dew | Latios's Dragon and Psychic moves ×1.2 | ≤6: both special stats ×1.5 · 7+: those moves ×1.2 | *new* |
| Figy Berry and its kind | 1/3, at 1/4 of its HP | ≤6: 1/8, at 1/2 · 7: 1/2, at 1/4 · 8+: today's | *new* |

### Abilities

All *new*: each is fixed in its ability's script today.

| Ability | Today | By generation |
|---|---|---|
| Snow Warning | hail | ≤8: hail · 9: snow |
| Protean, Libero | each move | ≤8: each move · 9: once each time it comes in |
| Battle Bond | Ash-Greninja | ≤8: Ash-Greninja · 9: Attack, Sp. Atk and Speed +1, once a battle |
| Intrepid Sword, Dauntless Shield | once a battle | 8: each time it comes in · 9: once a battle |
| Transistor | ×1.3 | 8: ×1.5 · 9: ×1.3 |
| Disguise, once broken | loses 1/8 | 7: nothing · 8+: loses 1/8 |
| Moody | accuracy and evasion too | ≤7: too · 8+: never them |
| Inner Focus, Oblivious, Own Tempo, Scrappy | not intimidated | ≤7: intimidated · 8+: not |
| Rattled, when intimidated | Speed +1 | ≤7: nothing · 8+: Speed +1 |
| Gale Wings | at full HP | 6: always · 7+: at full HP |
| Prankster on Dark types | no effect | ≤6: effect · 7+: none |
| Parental Bond, second blow | 25 % | 6: 50 % · 7+: 25 % |

### Catching

| Rule | Today | By generation | Where |
|---|---|---|---|
| Critical capture | from 31 species caught | 4: none · 5+: today's | `critical_capture_counts`, `…_factors` |
| Asleep or frozen | ×2.5 | 4: ×2 · 5+: ×2.5 | `catch_status_rates` |
| Net Ball, Repeat Ball | ×3 | ≤6: ×3 · 7+: ×3.5 | *new* |
| Dusk Ball | ×3.5 | ≤6: ×3.5 · 7+: ×3 | *new* |
| Lure Ball | ×3 | 4: ×3 · 7: ×5 · 8+: **?** | *new* |
| Heavy Ball | −20; +20, +30, +40 from 204.8, 307.2, 409.6 kg | 4: today's · 7+: −20; 0, +20, +30 from 100, 200, 300 kg | *new* |
| Quick Ball | ×5 | 4: ×4 · 5+: ×5 | *new* |
| Timer Ball | +0.3 a turn, up to ×4 | 4: +0.1 a turn · 5+: today's | *new* |
| Dream Ball, asleep | ×4 | 5 to 7: ×1 · 8+: ×4 | *new* |

### Experience and effort

| Rule | Today | By generation | Where |
|---|---|---|---|
| Formula | flat, by 7 (scaled if a story flag is on) | 4, 6: flat · 5, 7+: scaled by both levels, by 5 | *new*; the flag still turns it on |
| A trainer's Pokémon | ×1.5 | ≤6: ×1.5 · 7+: ×1 | *new* |
| Who gains | the whole party, even without the Exp. Share | ≤5: those who fought share it, half going to Exp. Share holders · 6, 7: each who fought, all of it; the others half, with the Exp. Share in the bag · 8+: the same, with no item | *new* |
| A Pokémon caught | gives experience | ≤5: none · 6+: gives it | *new* |
| Friendly, or late to evolve | ×1.2 each | ≤5: neither · 6+: ×1.2 each (late to evolve **?**) | *new* |
| Power items | +4 | ≤6: +4 · 7+: +8 | `ev_item_bonus` |

### Eggs and shiny Pokémon

| Rule | Today | By generation | Where |
|---|---|---|---|
| Destiny Knot | 5 values passed | ≤5: 3, as without it · 6+: 5 | *new* |
| Everstone | nature always passed | 4: one time in two · 5+: always | *new* |
| Hidden ability | 60 %, a male with Ditto too | 5: 60 % **?**, the mother only, never with Ditto · 6+: today's | *new* |
| Ball passed | the mother's, or either's in one species | ≤5: a Poké Ball · 6: the mother's · 7+: today's | *new* |
| Shiny | 1 in 4096 | ≤5: 1 in 8192 · 6+: 1 in 4096 | `shiny_rate` for the wild; *new* for the rest |

The Shiny Charm (three draws instead of one) and a Power item in the day
care (its stat always passed) are the same in every generation that has
them: nothing to set.

### On the map

| Rule | Today | By generation | Where |
|---|---|---|---|
| Poison | every 4 steps, cured at 1 HP | 4: today's · 5+: none | `poison_steps` |
| Money lost, with 5 badges | 64 × level | 4: 60 **?** · 5, 6: today's · 7+: **?** | `payout` |

The amounts for the other badges are the same from the fourth to the sixth.

## Doubtful

Sources: Bulbapedia, Poképédia and the Pokémon fandom wiki. Poképédia's
pages were read whole; the other two refuse direct reading, so they were
read through search extracts. **Where a value is doubtful, the engine keeps
its own**, and it is checked again before its code:

- Lure Ball from the eighth: ×4 for Bulbapedia; Poképédia gives ×5 for the
  ninth, broken by a bug.
- Late to evolve: ×1.2 for Bulbapedia, ×1.5 for Poképédia.
- Hidden ability in Black 2 and White 2: 80 % for Bulbapedia, 60 % for
  Poképédia. An ordinary ability's 80 %: Bulbapedia alone.
- Money lost with 5 badges in the fourth: 60 for Bulbapedia, 64 for
  Poképédia. The seventh counts trials, not badges; no amounts by badge were
  found for the eighth and ninth.
- Nest Ball: (41 − level) / 10 from the fifth, 40 before, for Bulbapedia;
  steps of 3, 2, 1 for Poképédia.
- Said by Bulbapedia alone: Protect in a row, a chance halved each time up
  to the fifth, a third after; the turn's order worked out again after each
  move from the eighth; sleep starting over when switched out in the fifth.
- Said by fandom alone: Sturdy holding on at 1 HP only from the fifth.

## Left out

- **Generations 1 to 3.** Moves are physical or special by their type; the
  first two have no abilities, and the first a single Special stat: another
  battle engine, not other numbers.
- **The data**: powers, PP, types' chart, base stats, learnsets. They are the
  project's own files. So a Generation 5 game removes the Fairy type and lets
  Steel resist Ghost and Dark in its data, not here.
- **Mechanics the engine does not have**: the Masuda method, the Catching
  Charm, the Exp. Charm, the catch rate by level and badges of the eighth and
  ninth. Each is a feature of its own.
- **Whether a mechanic exists**: Mega Evolution stays on in any generation if
  the game has its stones.
- **Terastallization and Dynamax**, as decided for the whole wave.

## Studio's projects

- A Studio project says no generation in its data: the setting is the game's,
  in `config/rules`, and empty after an import.
- What the project gives (level limit, effort limits, story switches) comes
  after the generation. None of it is a rule of the tables above, so nothing
  is overridden without the game asking.
- Its switch 50 still turns the scaled experience on, and 40 the strict
  sharing, in a generation that has neither.
- As it reads the project's moves, the engine corrects a few to the ninth
  generation's values (Recover and its kind at 5 PP, Luster Purge and Mist Ball at 95 power).
  With a generation from 4 to 8, those six keep Studio's, which are the older
  ones. The only data the setting touches.

## The work

1. **Built.** The `rules` config, its table, and every rule that is a field already;
   the experience, the eggs, the shiny odds; Studio's six moves.
2. The abilities, the types' immunities, the held items, the weather.
3. The balls, once the Safari's battle is merged.

Each with its spec, its wiki page ("Choose a generation's rules") and, for
each rule, a test at each generation where it changes, and one that an empty
setting changes nothing.

## Choices made

1. **The generations: 4 to 9.**
2. **A generation's last main pair speaks for it.** It matters for the
   Everstone (certain in Black 2 and White 2, one in two in Black and White).
3. **The abilities too**, the twelve lines above: a Generation 9 game expects
   snow and the new Protean.
4. **A doubtful value stays the engine's** until a second wiki confirms.
