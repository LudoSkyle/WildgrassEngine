# Feature 50 — Switching protagonists

A game may follow two heroes or more, one at a time: an event switches
from one to the other, and each keeps their own bag, money, party,
trainer, look and Pokédex until played again. The owner approved it on
22/12, with the PC shared by every protagonist, as the reference does.

## What the reference does

- **Switching.** `switch_player(from, to, ...)` takes six flags, all on
  by default: the bag, the party, the trainer, the appearance, the money
  and the Pokédex. For each part on, in that order, it sets the one
  played aside under the name `from` and leaves a new one in its place
  (an empty bag, no Pokémon, a new trainer, the default appearance, no
  money, an empty Pokédex), then takes back what was set aside under
  `to`, if anything.
- **The safe switch.** `switch_player_safe(to, ...)` reads the name of
  the one played from a game variable (51), does nothing if it is `to`,
  else switches from it and writes `to` there.
- **Each part alone.** Twelve words set one part aside or take it back
  (`empty_and_save_bag`, `retrieve_saved_bag`, and so on for the party,
  the trainer, the Pokédex, the money and the appearance). Taking back a
  party first sends the party there to the PC. Three more words merge a
  part set aside into the one played (`combine_with_saved_bag`,
  `..._pokedex`, `..._money`).
- **Taking Pokémon away.** `steal_pokemon(indexes, name, no_save)` takes
  the party's Pokémon at those indexes out; unless `no_save`, it keeps
  them under `name`, in the very place a party set aside under `name`
  lives. `retrieve_stolen_pokemon(name)` gives them back one by one, as a
  Pokémon received: the party, else the PC.
- **Unnamed.** Every word takes the name as optional: without one, it
  uses a single unnamed place.
- **Kept.** All of it lives in the PC's object, so the save keeps it.
- **The trainer** carries the play time and the badges: a new protagonist
  starts at 0:00 with no badge.

Its faults:

- Taking back a part that was never set aside (`nil`) crashes for the
  bag and the party: the first switch to a protagonist never played
  crashes at its first step.
- A named place is emptied once taken back, the unnamed one is not:
  `retrieve_saved_party` or `retrieve_stolen_pokemon` without a name, called
  twice, gives the same Pokémon twice.
- `retrieve_stolen_pokemon` counts each Pokémon as caught again in the
  Pokédex.

## What the engine does

A service, `Wildgrass.protagonists` (`WgProtagonistsService`, a new file
`party/protagonists.gd`), with a few words:

```gdscript
# Switch to "may": what the one played has is set aside under their name,
# what "may" had is taken back (new parts if "may" was never played).
Wildgrass.protagonists.switch_to("may")
# Only some parts: the bag and the money stay with whoever plays.
Wildgrass.protagonists.switch_to("brendan", [&"party", &"trainer", &"look", &"pokedex"])
Wildgrass.protagonists.current()            # "brendan"
Wildgrass.protagonists.has("may")           # true: something is set aside
# One part at a time, naming both sides (the reference's twelve words).
Wildgrass.protagonists.set_aside("rival", [&"party"])
Wildgrass.protagonists.take_back("rival", [&"party"])
# Pokémon taken away by a story event, given back later.
Wildgrass.protagonists.take_pokemon([0, 2], "stolen")
Wildgrass.protagonists.give_back_pokemon("stolen")
# A game's own part, switched with the others.
Wildgrass.protagonists.add_part(&"quests", quests.state, quests.restore, quests.reset)
```

- **Parts.** Each part is a name and three callables, as the save's:
  `state()`, `restore(state)`, `reset()`. The engine adds six, through
  the services that already own them: `bag` (`bag.state()`/`restore()`
  without the money), `money` (`bag.money`), `party`, `trainer`, `look`
  (`player_look`) and `pokedex`. A game adds its own with `add_part()`;
  `switch_to()` with no list switches every part.
- **What stays shared**: the PC's boxes, the day care, the story's flags
  and values, the quests, the clock and its play time, the map and
  everything else: the reference's list, nothing more.
- **`set_aside(name, parts)`** keeps each part's state under `name` and
  resets the part. **`take_back(name, parts)`** restores each part kept
  under `name` and forgets it; a part never set aside is left as it is.
  `switch_to(to, parts)` is `set_aside(current, parts)` then
  `take_back(to, parts)`, and makes `to` the current one; false, nothing
  done, if `to` is already played.
- **The current protagonist** is a story value, named by the service's
  `current_value` (`protagonist` by default): one place for it, read by
  conditions like any other value (`value:protagonist == "may"`). Unset,
  the one played is named `""`.
- **Taking back a party** while one is there sends the one there to the
  PC first, as the reference; refused, logged, if the PC cannot hold
  them all. In a switch the party there is always empty: nothing moves.
- **`take_pokemon(indexes, name, keep := true)`** takes the party's
  Pokémon at `indexes` out, an index not in the party skipped; kept, they
  are what a party set aside under `name` would be (the reference's shared
  place), replacing it. **`give_back_pokemon(name)`** puts each back in
  the party, else in a box, as Pokémon withdrawn from the PC: not caught
  again. One that fits nowhere stays kept under `name`.
- **Signal** `switched(from, to)` after a switch, and `parts_changed` after
  a `set_aside`, a `take_back` or `give_back_pokemon`: what reads the
  trainer, the Pokédex or the money outside their own signals refreshes
  then (the Studio layer's variables 1 to 3, below).
- **The save**: one new part, `protagonists`, holding the parts set aside
  by name (`{"set_aside": {name: {part: state}}}`). The current one is in
  the story's part. A part a game no longer adds is kept as it was.

Better than the reference:

- A protagonist never played starts new, in every part: no crash.
- Every place is emptied once taken back, named or not: nothing is given
  twice.
- A Pokémon given back is not counted as caught again.
- The play time is the game's (the clock's), not the trainer's: switching
  does not set it back to 0:00. The reference's trainer card and save
  show the time of the one played only; the engine shows the time the
  game was played.

Not done:

- The three `combine_with_saved_*` words: no Studio project uses them, and
  a game does it with the bag's, the Pokédex's and the money's own words.
  Tracked in the spec's Why.

## Studio

A new file, `studio/studio_player_words.gd`, at the bottom of the chain of
Studio's words (the one above extends it instead of `WgScriptContext`):

- `switch_player(from, to, switch_bag, switch_party, switch_trainer,
  switch_appearance, switch_money, switch_pokedex)` (GDScript has no
  named arguments: the flags in the reference's order, all true by
  default), `switch_player_safe(to, ...)`;
- `steal_pokemon(indexes, id_storage, no_save)`,
  `retrieve_stolen_pokemon(id_storage)` and its misspelled alias;
- the twelve `empty_and_save_*` / `retrieve_saved_*` words.

A name is any value (Studio's scripts use texts and numbers): the engine
keeps it as a text. Studio's bindings (`studio_bindings.gd`) set
`current_value` to variable 51, and write variables 1 to 3 (the trainer's
id, the species seen and caught) again after each change of parts. Like
the reference, variable 51 at 0 or unset counts as 1.

## Resources and objects

Nothing is read from disk. A switch builds each part's state as the save
does (the same `state()`), keeps it in a dictionary, and restores the
other side's: one dictionary per part per protagonist, no node. The party
binds its Pokémon again on restore, as on a load (icons fetched).

| Setting | Default | Studio | Mirage |
|---|---|---|---|
| `current_value` | `protagonist` | `variable_51` | not used |
| Parts switched | all six, and a game's | the flags given | not used |

## Spec ids

PTY-100 to PTY-119 (the party's page, a section "Switching
protagonists"), SAV-090 to SAV-099 (the save part), STU-380 to STU-389
(the words and bindings).
