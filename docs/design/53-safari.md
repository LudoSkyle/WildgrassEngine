# Feature 53 — The Safari

A zone where wild Pokémon are not fought but baited, muddied and caught
with Safari Balls. Approved, not built yet; the choices made are at the end.

## What the reference does

- One variable (50, the battle mode) at 5 turns the Safari on. Every wild
  battle is then a Safari one, no trainer sees the player, and no trainer's
  battle starts.
- The battle shows the player's back, never a Pokémon of the party. The
  menu has four buttons: **Ball, Bait, Mud, Run**. The key that brings the
  last ball back says how many Safari Balls are left.
- **Ball** takes a Safari Ball from the bag and throws it. With none left:
  a message, the Pokémon flees, the battle ends.
- **Bait** raises the catch stage by 1, and nine times in ten the flee
  stage by 1; else "is busy eating!".
- **Mud** lowers the flee stage by 1, and nine times in ten the catch
  stage by 1; else "is beside itself with anger!".
- **Run** always works.
- After each throw that does not catch, the Pokémon flees or "watches you
  carefully…". Its base flee rate is `(255 − catch rate + base Speed) / 2`,
  between 1 and 255, times its stage (`(2 + s) / 2`, or `2 / (2 − s)` below
  0); it flees when a draw from 0 to 254 is at most that.
- That is all: **nothing counts the steps, gives the balls, or ends the
  visit.** Each game writes it in its own events.

Its faults:

- The stages are meant to stop at −6 and +6, but the result of the limit is
  thrown away: they never stop.
- The catch rate once changed by the stage is written over the Pokémon's
  own, and the next throw multiplies it again: one Bait, then three balls,
  are thrown at ×1.5, ×2.25, ×3.4.

## What the engine does

### The battle

`WgBattleSetup.safari` (false), set by `start_wild()` while a visit is on,
or by `found.safari` for a single battle. In it:

- `WgBattleChoice` gains `bait()` and `mud()`; a ball is the item choice
  there is already, from the same bag. The party's Pokémon stay out: no
  ability, no experience, no move.
- The rules above, with both faults put right: stages between −6 and +6,
  and each throw starting from the species' own catch rate.
- The menu takes its four entries from the battle, so the engine's look and
  Studio's both show them. Studio's look uses the picture its projects
  already carry (`actions_safari_<language>`), and their two thrown
  pictures (`ball_s1` for the bait, `ball_s2` for the mud).
- A caught Pokémon goes to the party or a box, enters the Pokédex and may
  be nicknamed, as in any battle.

### The visit

A service, `Wildgrass.safari`:

```gdscript
# At the gate, once the player has paid.
Wildgrass.safari.enter(30, 500)   # Safari Balls, steps (0: no limit)
Wildgrass.safari.leave()          # takes back the balls left
```

- `is_on()`, `steps_left()`, `balls_left()`, and the signals `entered` and
  `ended(reason)`: `steps`, `balls` or `left`.
- The balls are the bag's `safari_ball` items: no second count. `enter()`
  gives them, the end takes back those left of the ones given.
- The steps are those the engine counts already
  (`Wildgrass.walkers.traveller_stepped`).
- At the last step, or after the battle in which the last ball was thrown,
  the visit ends: the `safari` config's message shows, and the player goes
  to its exit (a map and a cell). A visit is saved with the game.
- In an event's list: a `WgEventSafari` command, to enter or to leave.
- The price stays the event's business: it already has the words to ask,
  check and take money.

### Studio's games

Variable 50 at 5 is the Safari, read and written: a project whose events
set it by hand gets its Safari battles with no steps counted and no exit,
as in the reference. `docs/spec/event-scripts.md` already keeps trainers
from seeing the player there.

### The config `safari`

| Setting | Default | |
|---|---|---|
| `ball` | `safari_ball` | the item thrown |
| `balls`, `steps` | 30, 500 | what `enter()` gives when it is told nothing |
| `exit_map`, `exit_cell` | none | where the end of a visit sends the player; none: they stay |
| `side_effect_chance` | 0.9 | Bait's on the flee stage, Mud's on the catch stage |
| `bait_picture`, `mud_picture` | none | the thrown pictures; none: a plain round shape |

30 balls and 500 steps are the figures of most of the main games; to
confirm against two wikis when it is built.

## Choices made

1. **The visit** (balls given, steps counted, exit) is the engine's; the
   reference leaves it to each game.
2. **After the last ball**, the visit ends once that battle is over, as in
   the main games; the reference lets the player go on and only says so at
   the next throw.
3. **The Sample** gets no Safari Zone: the battle is checked by tests and by
   off-screen pictures.
