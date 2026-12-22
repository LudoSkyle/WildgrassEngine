This page covers followers: the Pokémon walking behind the player, people who walk along with it, and how the line behaves on doors, seams and saves.

> **Example:** the player's first Pokémon, a Vulpix, walks one step behind the player everywhere. For one chapter, a friend joins the line between them; inside the gym, nobody follows.

## Principle

`Wildgrass.followers` (a `WgFollowersService`) keeps a **line** of `WgFollower` nodes behind the traveller: people first, in the order added, then the Pokémon, then `guests` (someone else's Pokémon). A `WgFollower` is a `WgWalker` that replays its leader's steps one behind.

- **Each follower replays the step its leader made before**, in the same frame and for as long as the leader's new step: walking, running, jumping a ledge, sliding. Nothing blocks it, since its leader passed there. At rest, it faces its leader.
- **It is `through`**: it blocks no one, triggers nothing, opens no door, meets no wild Pokémon.
- **Arriving on a map** (a door, a warp, a loaded game), the first follower stands one cell behind the player, shown at once, the others hidden under it, unfolding as the player walks; where no step leads from there to the player (a wall), the line waits hidden on the player's cell. Between two maps that are both `outside`, each follower keeps its place beside the player. A reload keeps its places. Across a linked map's seam, it goes on in step.
- **It never belongs to a map**: as a map leaves, the line is taken out of it and put back beside the player.
- **The Pokémon says nothing** when talked to; in a Studio project, it turns toward the player and common event 5 runs, as Studio's follower speech.
- **The Pokémon shows its species' `character` sheet** ([Add a Pokémon](Add-a-Pokemon)): four rows, down, left, right, up, of four columns. Its walk plays all the time (`always_stepping`), it leaves no prints.
- **Someone the player leads walks ahead of the line** (`Wildgrass.walkers.lead(player, npc)`): the line follows the last one led, and the player again once it leads no one.
- **An event follows another event of its map** when its `follows` names that event's number: as the map is built, that event leads it, a step behind each of its steps (a runner and his partner on their round). A Studio event named with `[follow=ID]` follows event ID.
- **Moved by a script, a follower stays where it was left** while its leader stands; its leader stepping, it goes on from the cell its leader leaves.
- The line, `enabled`, `follow_party`, `pokemon_count`, `follow_chosen`, `chosen` (by its place in the party) and who is in it are saved with the game (the part `followers`); where they stand is not.

## Where things go

| What | Where | Format |
|---|---|---|
| The Pokémon's sheet | its species' `character` picture | 4×4 sheet |
| A person who follows | `res://characters/<name>.tscn` (any path) | scene, root `WgFollower` |
| A Pokémon scene of your own | project setting *wildgrass/followers/pokemon_scene* | scene, root `WgFollower` |

## Steps

1. **Make the first Pokémon follow.** A new game turns it off: set it once the game has started (in your introduction's event, or when the title says so):

   ```gdscript
   Wildgrass.title.game_started.connect(_on_game_started)


   func _on_game_started(_slot: int, new: bool) -> void:
   	if new:
   		Wildgrass.followers.follow_party = true
   ```

   The party's first Pokémon with HP left, not an egg, follows, and the follower changes whenever the party does. With none, none follows. A loaded game keeps what was saved.

   More of them: `Wildgrass.followers.pokemon_count = 3` (the first three alive, in the party's order; 0: none). One chosen alone, as a game's "Follow" choice on the party screen would ([Show the party and summary](Show-the-party-and-summary)):

   ```gdscript
   Wildgrass.followers.chosen = Wildgrass.party.at(2)
   Wildgrass.followers.follow_chosen = true   # it alone, none while it is fainted or away
   ```
2. **Or name the Pokémon.** For a scene, a Pokémon that is not in the party:

   ```gdscript
   Wildgrass.followers.follow_pokemon(&"vulpix")                 # form 0
   Wildgrass.followers.follow_pokemon(&"vulpix", 1, true, true)  # form 1, shiny, female
   Wildgrass.followers.stop_pokemon()
   ```

   An unknown species, or one with no `character` picture, is logged and nobody follows.
3. **Add a person.** Make a character scene whose root is a `WgFollower` (its `Sprite` a `WgCharacterSprite`, as any character: [Add an NPC](Add-an-NPC)); add a `WgTalk` to have it talk. Then:

   ```gdscript
   var friend := preload("res://characters/friend.tscn").instantiate() as WgFollower
   Wildgrass.followers.add(friend)      # after the people already there, before the Pokémon
   # … later …
   Wildgrass.followers.remove(friend)   # out of the line and off the map, not freed
   friend.queue_free()
   ```

4. **Keep the line off some maps.** The filter hook `followers_shown(shown, map)`:

   ```gdscript
   Wildgrass.hooks.add(&"followers_shown", &"no_gym", _followers_shown)


   func _followers_shown(shown: bool, map: WgMap) -> bool:
   	return shown and Wildgrass.maps.id_of(map) != &"gym"
   ```

   The line waits off that map, and comes back on the next one.

5. **Choose where the line stands after a warp.** The filter hook `followers_placed(how, map, why)` gets `behind` (one cell behind the player) or `kept` (between two maps outside: each where it was beside the player), and may answer either, or `waiting` (hidden on the player's cell until its first step). `why` is `arrived` after a warp, `shown` when the line is turned on again (`enabled`): then it gets `behind` on a map outside, `waiting` inside:

   ```gdscript
   Wildgrass.hooks.add(&"followers_placed", &"cutscene", _followers_placed)


   func _followers_placed(how: StringName, _map: WgMap, _why: StringName) -> StringName:
   	return &"waiting" if Wildgrass.story.has(&"in_cutscene") else how
   ```

## The followers in code

| Call or field | Does |
|---|---|
| `follow_pokemon(species, form, shiny, female)` | the line's Pokémon, in place of the one following; returns its `WgFollower`, or null |
| `stop_pokemon()` | no Pokémon follows |
| `follow_party` | the party's first Pokémon with HP left follows (off by default; a new game turns it off) |
| `pokemon_count`, `chosen`, `follow_chosen` | with `follow_party`: how many follow (1 by default); the one of the party chosen; true, it alone follows |
| `followed()` | the party's Pokémon following now, in line; each step of the player counts for those whose evolution counts steps ([Make Pokémon grow](Make-Pokemon-grow)) |
| `at(index)` | the line's follower at `index`, the first behind the player at 0; null past its end |
| `add(follower)`, `remove(follower)` | a person joins (hidden on the player's cell) or leaves the line |
| `guests` | someone else's Pokémon (`Array[WgPokemon]`), a partner's team: those able to fight follow after the party's. Not saved: set them again on a load |
| `held` | true: the line stays where it is as the player walks, a script moving its followers; false again, each goes on at its leader's next step. Not saved |
| `line`, `pokemon` | the line, the first behind the player; the line's Pokémon or null |
| `enabled` | false: no one follows (on by default; a new game turns it back on) |
| `is_shown()`, `put_back()` | whether the line shows on this map; the line back on the player's cell, hidden |

Signal `line_changed`. A follower freed leaves the line, which closes up. A person made in code, not from a scene, is not saved (logged, unless its `saved` is false: you add it again yourself). On a `WgFollower`: `leader`, the walker it follows; `species`, `form`, `shiny`, `female` for the Pokémon, `party_pokemon` the party's one it is; `stop()` ends its step where it goes and shows it; `stay_at(cell, level, direction)` puts it on a cell, where it stays until its leader steps.

**A Pokémon drawn your way**: set *wildgrass/followers/pokemon_scene* to a scene whose root is a `WgFollower`, with a `WgCharacterSprite` named `Sprite` (a scale, a shadow always shown under another name than `Shadow`, its `casts_shadow` off if the `movement` config's `shadow` is worn too, [Make the player walk](Make-the-player-walk#the-movement-config)). With a sprite of another kind, override `_dress(species_form, shiny, female) -> bool` in its script to draw it. The engine's own walks at 6 drawings a second.

## Check it

In a debug build, the pause menu's **Debug** page has a tool that turns following on and off ([Add a debug option](Add-a-debug-option)).

## See also

- [Make the player walk](Make-the-player-walk): the walker's fields a follower has too.
- [Give the player a Pokémon](Give-the-player-a-Pokemon): the party `follow_party` reads.
- [Add an NPC](Add-an-NPC): a character scene and what it says.
