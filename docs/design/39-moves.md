# Moves with their own rules

Design 33 built the battles and the procedures its steps needed. The
other moves with a rule of their own come here, batch by batch, each move
in its own pull request. Each batch reads the reference first. What the
reference shows stays exact, and each departure carries its own line
"Why: Better than the reference: …". A behaviour kept although the main
games differ is stated in the spec as it is, with no Why.

Text ids are Studio's (file:line). Each id stands for its three lines,
said of the player's Pokémon (+0), of a wild foe (+1) and of a trainer's
foe (+2).

## The frame

- A procedure takes the name of Studio's move data (its battle method
  without `s_`): `disable`, `leech_seed`, `payday`, `substitute`,
  `heal_block`. Each is one file in `battle/procedures/`, registered in
  `PROCEDURES`. Each of batch 1 has one.
- An effect is one file in `battle/effects/`, as `disable.gd` already
  is.
- The end of the turn already runs in the reference's order: by kind of
  effect, each Pokémon's own effects first, by raw Speed. Leech Seed's
  drain falls in that first band, as the reference's does.
- **Two shared tools come with batch 1. Later batches use them, and no
  second way is added:**
  - **`_BattleHealth.can_heal(battle, battler, blockable := true)`** is
    the only gate of every heal in battle: moves, held items, abilities,
    terrain, Leech Seed, drains, and later Ingrain and the rest. It is
    false at full HP, and under Heal Block unless `blockable` is false.
    The bag's items and Regenerator pass false, as the reference's do.
    - `heal()` asks it, and says 19:890 "{pokemon} was prevented from
      healing due to Heal Block!" when Heal Block refuses.
    - A heal the reference keeps silent asks `can_heal` before calling
      `heal()`, and says nothing.
  - **The substitute's test** (`meets()` of `effects/substitute.gd`)
    says whether a move reaches a target behind its doll. It does not
    when all three hold:
    - the target has the doll;
    - the user is not the target;
    - the move lacks the `bypasses_substitute` flag (Studio's
      `isAuthentic`).
    There is no separate sound test, as in the reference.

## Batch 1

Batch 1 is built: Disable, Heal Block, Substitute, Leech Seed and Pay
Day (MOV-084 to MOV-090, BTL-135 to BTL-140, TRN-012, TRN-086).

**Pay Day's coins:** as the reference's, but a prize item doubles the
coins picked up after a wild battle too, as the main games, where the
reference's doubles them only in a trainer's battle. A capture, a foe
that ran away and the level the coins are counted at stay as the
reference's: only one of the three wikis says otherwise.

**Cursed Body:** it acts on any blow, contact or not (RCT-052), as the
main games, where the reference's acts only on a blow that made
contact: the three wikis agree.

**After a blow a doll took:** a drain gives HP, as the main games; no
recoil, as the reference's, since only one of the three wikis says the
main games give it. Each is one line, `RECOIL_FROM_A_DOLL` and
`DRAIN_FROM_A_DOLL` in `battle_formulas.gd`, with its test (BTL-137).

## Batch 2

Attract is built (MOV-091, MOV-092): as the reference's, but the love
ends as the loved one leaves or faints, as the main games. A move aimed
elsewhere stays free, as the reference's: one wiki only says otherwise.

Taunt is built (MOV-093, MOV-094): as the reference's, but a turn more
on one that acted already that turn, as the main games.

The mental list is `battle_mental.gd`; Oblivious cures from it a love or
a taunt it has after each action (RCT-066), what it keeps off, where the
reference's cures the whole list.

Mental Herb ends every mental effect on its holder after an action
(HLD-048, HLD-049), as the main games, where the reference's ends only
the first; Oblivious cures before it, as the reference's.

Aroma Veil keeps a mental effect's move off its holder and its allies,
Disable and Heal Block too, and Cursed Body off them (RCT-067, RCT-068),
as the main games, where the reference's keeps off its holder only, the
moves Studio flags as mental. An ally's ability is asked too when a move
reaches a target (`_ability_immune()`).

## Batch 3

Rest is built (MOV-138 to MOV-141), with its own checks, as the
reference's: Insomnia, Vital Spirit, Sweet Veil, full HP, Electric and
Misty Terrain. As the main games, an ally's Sweet Veil and Leaf Guard in
the sun make it fail too, and Early Bird keeps its user asleep one turn.

Yawn is built (MOV-142 to MOV-145): drowsy, then asleep at the end of
the next turn, as the reference's, its doll as the substitute's test
says. Its Sweet Veil is its target's side's, as the main games. A
status's preventions now ask the target's allies' abilities too
(`give_status()`), so an ally's Sweet Veil keeps sleep off (RCT-017).

## Batch 4

Leppa Berry is built (HLD-050, HLD-051), as the reference's: at the end
of a turn, a move at 0 PP gets back 10 PP, at most its most. A berry
asking for a move eaten through Pluck restores its eater's move, the one
`battle_items.gd`'s `eat()` picks.

Cheek Pouch is built (RCT-069, RCT-070): once its holder has eaten a
berry (`eat()` tells the eater's effects, `on_berry_eaten`), its banner
and a third of its HP, as the reference's, but once through Pluck and
after the berry's effect, as the main games.

Black Sludge is built (HLD-052, HLD-053), as the reference's: a Poison
type gets 1/16 of its HP back, its banner first, as `can_heal` allows;
another holder loses 1/8, unless Magic Guard.

Liquid Ooze is built (RCT-071 to RCT-073): a drain from its holder hurts
the drainer instead, full or not (`drain()` asks `on_drain_prevention`
before `can_heal`), as the reference's; Leech Seed's too and not a
drainer with Magic Guard, as the main games.

## Batch 5

Rough Skin and Iron Barbs are built (RCT-074, RCT-075), one effect, as
Rocky Helmet: as the reference's, but not on a user with Magic Guard, as
the main games. Pluck's user knocked out by them eats nothing, as the
reference's (MOV-077).

Red Card is built (HLD-054, HLD-055), as the reference's: a `dragged`
request of `switch_requests`, the card used up; nothing when its user
has no one to come, rampages, already leaves or takes added effects off
with Sheer Force. U-turn into it leaves that way only, as the main games
(MOV-146).

Suction Cups keeps a Red Card's target in, as the main games, the card
used up all the same (HLD-056).

Eject Button is built (HLD-057, HLD-058), as the reference's: a request
of `switch_requests` for its holder, its trainer choosing; the test of
who can be replaced is `replaceable()` of `battle_trainer.gd`, shared
with Red Card. U-turn's user stays when its target leaves by it, as the
main games (MOV-147); Dragon Tail drags out no one already leaving
(MOV-148).

In a double battle, a spread move hitting two of the player's Eject
Button holders makes both leave, as the reference's: `_switch_as_asked()`
of `battle.gd` keeps the requests left while it waits for the player's
choice, and plays them once it is made (HLD-057).

Emergency Exit and Wimp Out are built (RCT-076 to RCT-081), one effect:
marked by a move's blows, asked in `on_post_action_event` so that a
multi-hit move counts as one and a wild holder's flight ends the battle
after the action; U-turn asks its targets' `leaves_after_action()`
(MOV-149). Damage that is no move's reaches it through `on_post_hurt`,
which `battle.hurt()` asks: in an action, it waits for the action's end;
else it asks at once, and `battle.gd` plays the switch requests made at
the end of the turn with the fainted's replacements, and those made as
one comes in once it is in.

Spikes is built (MOV-150, MOV-151), as the reference's: a side effect
for the battle, its layers hurting a grounded Pokémon in `on_switch_event`.
A Pokémon knocked out as it comes in ends the battle when it is the last,
and a trainer's next comes at once (BTL-141), through `enter()` of
`battle_field.gd` and `send_next()` of `battle_trainer.gd`. Follow-ups:
nothing removes the spikes yet (Rapid Spin, Defog); Toxic Spikes,
Stealth Rock and Sticky Web come one each, Emergency Exit asked by
their damage as by Spikes' (RCT-081).

Toxic Spikes is built (MOV-152, MOV-153), as Spikes: a side effect, its
two layers poisoning in `on_switch_event` through `give_status()`, a
grounded Poison type taking them away (`kill()`). Follow-up as Spikes':
nothing else removes them yet.

Stealth Rock is built (MOV-154, MOV-155), as Spikes: a side effect, its
damage Rock's factor on the one coming in (`type_factor()` of
`battle_formulas.gd`) times 1/8. Follow-up as Spikes': nothing removes
them yet.

Sticky Web is built (MOV-156, MOV-157), as Spikes: a side effect, its
Speed -1 through `change_stage()` with no launcher. Follow-ups: nothing
removes the hazards yet (Rapid Spin, Defog, Court Change); Mirror Armor,
which the reference lets send the drop back to the web's user, is not
built.

Rapid Spin is built (MOV-158, MOV-159): what an effect's
`rapid_spin_affected()` says it takes leave of, at once through
`remove_effect()` of `battle_statuses.gd`, which says its words
(`on_delete`): each hazard knows its side for them, and a Poison type
takes Toxic Spikes away the same way.

Defog is built (MOV-160, MOV-161): Rapid Spin's leave taken on each side,
and on its targets' side Reflect, Light Screen, Aurora Veil and Mist.
The fog, a battle weather since (WTR-036), it lifts first (MOV-182).
Safeguard, built since (MOV-178 to MOV-181), is blown away with the
walls.

Court Change is built (MOV-162, MOV-163): the two sides' effects swapped,
each effect that knows its side taking its new one through the
`on_side_swap()` hook (its words, whom it guards).

Tidy Up is built (MOV-164, MOV-165): for each Pokémon on the field what
Rapid Spin takes away and its doll, then the hazards on its side;
`remove_effect()` now ends the effect first (a doll's picture back).

Batch 6 starts with Gastro Acid (MOV-166, MOV-167). The gate is the
battler's `ability` itself: it reads none while the effect
`ability_suppressed` holds, as the reference's `battle_ability_db_symbol`,
so `ability_of()` and every direct read go through it with no call site
changed; the Pokémon's own stays in `own_ability`. Follow-up: Baton Pass,
not built, would pass the suppression on, as the reference's.

Klutz is built (ABL-068, ABL-069). The item gate is the battler's
`active_item()`, as the reference's `battle_item_db_symbol`: none under
Klutz, its held item else; every read of an item's effect goes through it
(`item_of()`, Iron Ball and Air Balloon's grounding, Heavy-Duty Boots,
Light Clay, Grip Claw, Safety Goggles…), while `held_item` stays for what
is held (Thief, Trick, Mega Evolution, experience and money items).
Embargo and Magic Room will add their checks to `active_item()`.

Embargo is built (MOV-168, MOV-169). Its effect answers the
`on_held_item_use_prevention()` hook, as the reference's, and
`active_item()` reads none while one of the battler's effects does. The
bag's refusal on a Pokémon under it (`refusal_of()` of `battle_bag.gd`)
is asked of the player's choice and of the AI's. Follow-up: Baton Pass,
not built, would pass it on, as the reference's.

Magic Room is built (MOV-170, MOV-171), closing batch 6. As the
reference's `terrain_effects`, the gate asks the field's effects too, so
it takes the battle: `active_item(battle)`, every call site passing it
(a site missing it does not parse). Its effect answers the same hook; its
move toggles it, once per use. The bag's items still work under it, as
the reference's.

Baton Pass is built (MOV-172, MOV-173), the first of the last row. As
the reference, its user leaves marked (`baton_pass`); what passes is
taken before it is recalled (the engine resets a leaving Pokémon before
the switch's events, the reference after) and given right before the
newcomer's switch events: the stages, confusion again, then each effect's
`on_baton_pass()`. Of the reference's passing effects, those built here
pass: Leech Seed, the doll, Focus Energy, Gastro Acid's suppression,
Embargo, Mean Look's hold, Aqua Ring (MOV-183, MOV-184), Perish Song
(MOV-185, MOV-186), Lock-On (MOV-187, MOV-188), Laser Focus (MOV-189),
Curse (MOV-190, MOV-191), Magnet Rise (MOV-192, MOV-193); Dragon Cheer,
not in Studio's moves, is left out.

Happy Hour is built (MOV-174, MOV-175). As the reference, a mark on the
field till the battle ends, whoever used it; `times()` of
`battle_trainer.gd` doubles the money won for it as for a prize item, the
two making four. As the reference, the coins picked up after a wild
battle are not doubled for it: of the wikis, only Poképédia says they
are. Used again, as the reference's, it does nothing more; the engine
still says its use, having no check before it.

Infiltrator is built (ABL-070, ABL-071). The doll's test (`meets()` of
the substitute) asks the user's ability itself, so every reader of it
goes past the doll for Infiltrator; the three checks of their own (the
blow, Leech Seed, Heal Block) are gone. Unlike the reference, whose
Infiltrator goes past the doll with its damage only, its status, stages
and Yawn go through too, and past Mist, as the main games. Kept as the
reference: a doll still keeps an Infiltrator's Thief or Trick off its
holder's item (`can_lose()`) and Heal Pulse off its holder. Safeguard,
built since, lets an Infiltrator through with its banner, as the
reference's, and its Yawn too, as the main games (MOV-180). Sky Drop,
built since (MOV-194), never goes past the doll, Infiltrator or not, as
the reference's. Transform, built since (MOV-198), the same.

Psychic Noise is built (MOV-176, MOV-177). As the reference, its
procedure is `basic`'s, then Heal Block's effect on each target it hurt,
so its heals go through `can_heal()` as Heal Block's; Aroma Veil keeps
it off in the procedure, not as an immunity, the blow still landing. Its
block lasts 2 turns counting the one it came, Heal Block's count, as the
main games, not the reference's 3. One under Heal Block already keeps
the longer, as the reference's two blocks side by side, its end said
once.

The healing berries are built (HLD-059 to HLD-061), closing the last
row. As the reference, `healing_berry.gd` eats Oran, Sitrus, Berry
Juice and the five confusing berries once a blow of another's move or a
turn's end leaves their holder low, their HP through `heal()`, so under
Heal Block they are eaten for nothing, as the reference's; Enigma Berry
(`enigma_berry.gd`) waits for a super effective blow. Gluttony, Ripen,
Unnerve and As One are read by their id. Ripen doubles Enigma Berry's
quarter too, as the main games; the reference's leaves it out.
Unnerve's and As One's words as they come in are said (ABL-072,
ABL-073), as the reference's: As One says it has two Abilities, not
Unnerve's line, and raises its form's stat as Moxie.

A healing berry eaten through Pluck or Bug Bite acts by its own rule on
its eater (HLD-062), as the reference's: `eat()` of `battle_items.gd`
makes the berry's effect for the eater and asks its `eaten_by_force()`
first, the item's use else (Leppa, Persim, the stat berries).

## Later batches

Each batch is read from the reference first, as batch 1 was. These come
from design 33's waiting list, with what step 1 to 8's effects will do
once they come.

| Batch | Moves and effects | What they meet | Hooks into |
|---|---|---|---|
| 2 | Attract, Taunt; Aroma Veil; Mental Herb | Oblivious cures them after an action | `on_post_action_event`; Assault Vest's refusal; one "mental" list (Attract, Taunt, Encore, Torment, Disable, Heal Block) read by Oblivious, Aroma Veil and Mental Herb |
| 3 | Rest, Yawn | their own checks against Sweet Veil; Yawn tests the doll | `status_guard.gd`; the substitute's test |
| 4 | Leppa; Cheek Pouch; Black Sludge; Liquid Ooze | a berry asking for a move has its own rule; today Pluck eats it with no effect | `battle_items.eat()` choosing its move; `can_heal`; the drain |
| 5 | Red Card, Eject Button, Emergency Exit, Suction Cups, Rough Skin, Iron Barbs, the spikes | U-turn reads its target's Red Card; the spikes read "grounded" | `switch_requests`; Rocky Helmet's pattern; `is_grounded()` |
| 6 | Gastro Acid, Klutz, Embargo, Magic Room | brought with the first of them a game needs | one gate in `ability_of()` and `item_of()`, once the direct reads go through it |
| — | Happy Hour, Baton Pass, Infiltrator, Psychic Noise, the healing berries | Happy Hour and Pay Day: their money added to the money won | Happy Hour doubles `battle.prize`; Baton Pass passes the seed and a new doll; the others use `can_heal` and the substitute's test |
