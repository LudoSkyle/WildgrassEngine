This page covers badges: the list of those a player can win, giving and taking them, and reading them in conditions and code.

> **Example:** your region has eight gyms. Beating Brock gives the Boulder Badge; the guard of Route 3 lets the player through from 1 badge on; the save cards and the money lost in a defeat count them.

## Principle

The player keeps the badges won as a trainer: `Wildgrass.trainer` (`WgTrainerService`), saved with the game in its `trainer` part.

- The `trainer` config (`WgTrainerConfig`) lists the badges that exist, by id, in the order a trainer card shows them. By default, `badge_1` to `badge_8`.
- A badge not in that list is refused, and logged once: a typo never becomes a ninth badge.
- Each badge counts once. A new game has none.
- What counts them: the save cards (`badges` in the summary, see [Save the game](Save-the-game)) and the money lost in a defeat (`payout`, see [Tune battles](Tune-battles)).

## Where things go

| What | Where | Format |
|---|---|---|
| The badges that exist | `res://config/trainer.json` or `.tres` | `WgTrainerConfig`, field `badges` |
| The badges won | the saved game, part `trainer` | `"badges": ["boulder", "cascade"]`, in the config's order |
| A condition on badges | any `condition`, `states` or `ask` field | `badge:boulder`, `badges:3` |

## Steps

1. **Name your badges**, in order, in `res://config/trainer.json`:

   ```json
   { "badges": ["boulder", "cascade", "thunder", "rainbow", "soul", "marsh", "volcano", "earth"] }
   ```

   An empty id or one written twice is logged and left out.
2. **Give one** when the gym leader is beaten:

   ```gdscript
   Wildgrass.trainer.give_badge(&"boulder")
   ```

   Play your own jingle and say your own words: the engine plays nothing and says nothing.
3. **Let the guard through from 1 badge on.** On the guard, add a `WgShowIf` child whose `condition` is `!badges:1`.
4. **Read them in code:**

   ```gdscript
   if Wildgrass.trainer.has_badge(&"cascade"):
   	print("%d badges" % Wildgrass.trainer.badge_count())
   ```

## Conditions

| Term | True when |
|---|---|
| `badge:boulder` | the badge `boulder` was won |
| `badges:3` | at least 3 badges were won |

A story value named `badges` (`badges >= 3`) is your own, set with `Wildgrass.story.set_value()`: it does not count the badges.

## The trainer config

| Field | Default | Meaning |
|---|---|---|
| `badges` | `["badge_1", …, "badge_8"]` | the badges a player can win, in a card's order |
| `card_condition` | `""` | the pause menu's trainer card entry shows while it holds (see [Show the trainer card](Show-the-trainer-card)) |

## The badges in code

On `Wildgrass.trainer`:

| Member | Meaning |
|---|---|
| `give_badge(id) -> bool` | gives it; false if the config does not list it |
| `take_badge(id) -> bool` | takes it back; false if the config does not list it |
| `has_badge(id) -> bool` | whether it was won |
| `badge_count() -> int` | how many were won |
| `config() -> WgTrainerConfig` | the `trainer` config |
| signal `badges_changed` | a badge was given or taken, or a game loaded or started |

## In a Studio project

Studio numbers its badges: 8 for each of 6 regions. The Studio module lists 48, `badge_1` to `badge_48`: region `r`'s badge `n` is `badge_<(r − 1) × 8 + n>`. Its scripts call `$trainer.set_badge(n, region)`, `$trainer.has_badge?(n, region)` and `$trainer.badge_counter`; written by hand, `game_trainer.set_badge(1)` (see [Studio: write scripts by hand](Studio-Write-scripts-by-hand)). A badge or a region out of range is logged and changes nothing.

## Check it

Give a badge from an event or your code, then save: the save card shows 1 badge. Lose a battle: the money lost is `16 × the party's highest level`.

## See also

- [Set story flags](Set-story-flags): conditions and their terms.
- [Save the game](Save-the-game): what the save cards show.
- [Tune battles](Tune-battles): the money lost by the badges.
- [Show the trainer card](Show-the-trainer-card): the badges' pictures on the card.
