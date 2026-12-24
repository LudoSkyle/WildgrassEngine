# Feature 54 — A generation's rules: what is left

The `rules` config's `generation` is built: its table, the rules that were
fields already, the experience, the eggs, the shiny odds and Studio's six
moves. The whole proposal, approved on 2026-12-24, is in `archive/`. Left:
rules fixed in the code today, each to become a field of `rules`, its default
being today's value, with a test at each generation where it changes.

"≤6" means from the fourth to the sixth. Within a generation, its last main
pair decides.

## Next: types, items, weather and abilities

| Rule | Today | By generation |
|---|---|---|
| Paralysis: Electric types | immune | ≤5: not · 6+: immune |
| Weather from an ability | 5 turns | ≤5: no end · 6+: 5 turns |
| Powder moves on Grass types | no effect | ≤5: effect · 6+: none |
| Ghost types held in (Mean Look…) | never | ≤5: held · 6+: never |
| Gems | ×1.3 | 5: ×1.5 · 6+: ×1.3 |
| Soul Dew | Latios's Dragon and Psychic moves ×1.2 | ≤6: both special stats ×1.5 · 7+: those moves ×1.2 |
| Figy Berry and its kind | 1/3, at 1/4 of its HP | ≤6: 1/8, at 1/2 · 7: 1/2, at 1/4 · 8+: today's |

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

## Then: the balls

After the Safari's battle is merged.

| Rule | Today | By generation |
|---|---|---|
| Net Ball, Repeat Ball | ×3 | ≤6: ×3 · 7+: ×3.5 |
| Dusk Ball | ×3.5 | ≤6: ×3.5 · 7+: ×3 |
| Lure Ball | ×3 | 4: ×3 · 7: ×5 · 8+: **?** |
| Heavy Ball | −20; +20, +30, +40 from 204.8, 307.2, 409.6 kg | 4: today's · 7+: −20; 0, +20, +30 from 100, 200, 300 kg |
| Quick Ball | ×5 | 4: ×4 · 5+: ×5 |
| Timer Ball | +0.3 a turn, up to ×4 | 4: +0.1 a turn · 5+: today's |
| Dream Ball, asleep | ×4 | 5 to 7: ×1 · 8+: ×4 |

## Doubtful

The engine keeps its own value until two of Bulbapedia, Poképédia and the
Pokémon fandom wiki agree:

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
