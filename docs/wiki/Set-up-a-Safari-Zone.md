This page covers a visit to a Safari Zone: the Safari Balls it gives, the steps it lasts, its end, and `Wildgrass.safari` in code.

> **Example:** at the gate, the player pays $500 and gets 30 Safari Balls for 500 steps. In the zone, every wild Pokémon is baited, muddied or caught, never fought. At the 500th step, or once the battle of the last ball is over, "Your Safari Game is over!" and the player stands at the gate again, the balls left taken back.

## Principle

`Wildgrass.safari` (a `WgSafariService`) runs one visit at a time.

- **While a visit is on**, every wild battle is a Safari one (see [Start a wild battle](Start-a-wild-battle#a-safari-battle)); a trainer's battle is as ever.
- **The balls** are the bag's `safari_ball` items: a visit gives them, its end takes back those left of the ones given. Balls the player already had stay theirs.
- **The steps** counted are the ones the player walks: not a jump nor a slide, nor one while a script runs or a screen is open.
- **It ends by itself** at its last step, where no wild battle starts, or once the wild battle in which its last ball was thrown is over. The balls are taken back, the end is said, and the player goes to the exit through a fade, the event list under way stopped. With no exit set, the player stays where they are and the list goes on.
- **A black-out** ends it too, unsaid: the player is sent where a defeat sends them.
- **The price** is your event's: ask, check the money, take it.
- A visit is saved with the game (part `safari`).

A game that never calls `enter()` has no visit: nothing changes for it.

## Where things go

| What | Where | Format |
|---|---|---|
| The balls and steps given, the exit, the end's text | `res://config/safari.json` or `.tres` | a `WgSafariConfig` (see [Tune battles](Tune-battles#the-safari-config)) |
| The gate, its price and its words | the gate map's events | `WgEventSafari` and other commands, or a script |
| The zone's Pokémon | the zone's maps | as any map (see [Add wild Pokémon](Add-wild-Pokemon)) |

## Steps

1. **Set the exit** in `res://config/safari.json`: the gate's map and a cell of it.

   ```json
   {"exit_map": "safari_gate", "exit_cell": {"x": 6, "y": 4}}
   ```

2. **Let the player in** from the gate's event, once they said yes:

   ```gdscript
   if Wildgrass.bag.money < 500:
   	await Wildgrass.dialogue.say("gate.not_enough")
   elif Wildgrass.safari.enter():   # the config's 30 balls and 500 steps
   	Wildgrass.bag.spend(500)
   	await Wildgrass.maps.transfer(&"safari_zone", Vector2i(10, 18))
   ```

   In an event's list: a `WgEventSafari` with `action` `ENTER`, then the command that moves the player.

3. **Let the player out early** on the way back through the gate: `Wildgrass.safari.leave()`, or a `WgEventSafari` with `action` `LEAVE`. It says nothing and moves no one: the event does.

4. **Write the end's words**: the text `wg.safari.over` in your translation file, or another key in the config's `end_text`; empty, nothing is said.

## Run the visit yourself

To count and end the visit in your own events, name a story value in the config, `{"mode_variable": "in_safari"}`, and set it to 5 (`mode_number`) at the gate. While it is there, every wild battle is a Safari one; no ball is given, no step counted, and nothing ends until you set it back. A visit of `enter()` sets it to 5 too, and to 0 as it ends.

A Studio project does this with variable 50: events that set it to 5 work as they are, and no trainer's sight spots the player there. Such a project can use `Wildgrass.safari.enter()` instead to get the balls, the steps and the exit.

## The visit in code

| Call | Does |
|---|---|
| `enter(balls, steps)` | begins a visit; `steps` 0: no limit; either left out: the config's. False, logged, during a visit or if the bag cannot take the balls: take the money after |
| `leave()` | ends it at once, the balls left taken back; false with no visit |
| `is_on()` | a visit is under way |
| `in_zone()` | every wild battle is a Safari one: a visit is under way, or your events set the config's `mode_variable` |
| `steps_left()` | the steps left; -1 with no limit, 0 with no visit |
| `balls_left()` | the balls left of those given; 0 with no visit |
| `config()` | the `WgSafariConfig` |

| Signal | When |
|---|---|
| `entered` | a visit began |
| `ended(reason)` | it is over, the player at the exit: `steps`, `balls`, or `left` (`leave()`, a black-out) |

## See also

- [Start a wild battle](Start-a-wild-battle#a-safari-battle): the Safari battle and its four choices.
- [Tune battles](Tune-battles#the-safari-config): the `safari` config.
- [Event commands](Event-commands): `WgEventSafari`.
- [Save the game](Save-the-game): the `safari` part.
