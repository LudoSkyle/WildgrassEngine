This page covers the bag in battle: which items can be used, what each kind does, balls and how a catch is drawn, and adding a kind or a ball rule of your own.

> **Example:** in a wild battle the player gives their Pikachu a Super Potion, then throws a Dusk Ball at a Gastly in a cave at night, and catches it on the third shake.

## Principle

**BAG** on the battle screen opens the bag in its battle mode: the pockets of the `bag` config's `battle_pockets` (empty: all), and in them only the items whose `battle_usable` is on.

- An item's **`kind`** decides what it does in battle; its **`data`** holds its numbers. A kind with no battle use says "This isn't the time for that!" (`wg.bag.not_now`).
- A **ball** (`ball`) and a **fleeing item** (`fleeing`) act at once, before the foe chooses.
- An item used **on a Pokémon** opens the party screen, which shows "Able" or "Not able"; a PP item then asks the move. An item marked `active` (X items) works on the Pokémon on the field, nothing asked.
- Other items wait for their turn: after switches, before moves.
- A `consumed` item leaves the bag when chosen. One that can do nothing by its turn says "But it had no effect!" and goes back to the bag.
- A trainer's AI uses the same kinds, from its own `bag`, and only when it would work (see [Add a trainer](Add-a-trainer)).
- Everything acts on the battler; the Pokémon gets it back at the battle's end.

## Where things go

| What | Where | Format |
|---|---|---|
| An item | `res://items/<id>.tres` | `WgItem`: `kind`, `data`, `battle_usable`, `consumed` |
| The pockets shown in battle | `res://config/bag.json`, `battle_pockets` | pocket ids |
| Catching rules | `res://config/battle.json` | `WgBattleConfig`, group *Catching* |
| The ball's sounds | `res://config/audio.json` | roles `ball_bounce`, `ball_shake`, `ball_caught`, `ball_break`, `ball_deflect`, `caught` |
| The words | your translations | keys `wg.battle.item.*`, `wg.battle.ball.*`, `wg.bag.not_now`, `wg.bag.no_effect`, `wg.bag.no_room`, `wg.bag.out_of_sight` |

## Steps

1. **Make the item.** Create its `WgItem` (see [Add an item](Add-an-item)), and in the Inspector turn on `battle_usable`.
2. **Give it a kind and its data**, from the table below. A Super Potion: `kind` `heal`, `data` `{"hp": 60}`. A Dusk Ball: `kind` `ball`, `pocket` your balls' pocket, `data` `{"catch_rate": 1.0, "catch_rule": "dusk"}`.
3. **Put its pocket in battle.** If `battle_pockets` is set in `res://config/bag.json`, the item's pocket must be in it (see [Set up the bag](Set-up-the-bag)).

## The kinds

| `kind` | `data` | Does | Refused when |
|---|---|---|---|
| `heal` | `hp`, `hp_rate` (part of max HP, 0 to 1), `statuses` (`poison`, `burn`, `paralysis`, `freeze`, `sleep`, `confusion`, `fainted` to revive), `friendship` | HP, statuses, confusion; a revive brings a fainted Pokémon back | it would do nothing |
| `pp` | `pp`, `friendship` | PP to one move, asked | every move full |
| `all_pp` | `pp`, `friendship` | PP to every move | every move full |
| `stat_boost` | `stat` (`attack`… `accuracy`, `evasion`), `count` (1), `friendship` | stages up, on the Pokémon on the field | fainted, or the stage at +6 |
| `focus` | `friendship` | the critical stage +2 while out (Dire Hit) | it has it already |
| `mist` | `friendship` | the player's side protected from stat drops for 5 turns (Guard Spec) | Mist already there |
| `ball` | below | thrown at the foe | no room in the party nor the boxes; the foe out of reach (Fly, Dig) |
| `fleeing` | | runs away, sure (Poké Doll) | a trainer's battle, or one that cannot be fled |

The same `data` serves out of battle (see [Make an item usable](Make-an-item-usable)).

## Balls

A ball's `data`:

| Key | Meaning | Default |
|---|---|---|
| `catch_rate` | the ball's factor: Poké Ball 1, Great Ball 1.5, Ultra Ball 2 | `1.0` |
| `catch_rule` | a rule that changes the species' rate (below) | none |
| `always` | catches every time (Master Ball) | `false` |
| `thief` | can be thrown at a trainer's Pokémon | `false` |
| `caught_friendship` | the caught Pokémon's friendship (Friend Ball: 200) | its own |
| `caught_heal` | the caught Pokémon is healed (Heal Ball) | `false` |

The caught Pokémon keeps its ball (`WgPokemon.ball`).

**Blocked**: in a trainer's battle (unless `thief`), when the species' `catch_rate` is 0, or while the `battle` config's `no_catch_flag` is set. The ball is knocked away and goes back to the bag; with `blocked_ball_lost` on, it is lost.

**The catch**, for a foe of max HP `M` and HP `H`:

- `a = floor((3M − 2H) × rate × catch_rate × status / 3M)`, where `rate` is the species' `catch_rate` through the ball's rule, and `status` the config's `catch_status_rates` (sleep, freeze 2.5; poison, toxic, paralysis, burn 1.5).
- A **critical capture** may come first: its chance grows with the species caught (`critical_capture_counts` 31, 151, 301, 451, 601 → `critical_capture_factors` 0.5 to 2.5). It needs one shake. The `critical_capture` effect sounds as its ball is thrown, once you name it in the `audio` config ([Play music and sounds](Play-music-and-sounds)); the Studio import names none.
- Else `a` of 255 or more catches; below, four shake tests, the first failure frees the Pokémon. The messages say how many shakes it held (`wg.battle.ball.shake_0` to `shake_3`).
- Caught: "Gotcha! … was caught!", the experience, then the welcome (see [Start a wild battle](Start-a-wild-battle)). Not caught: the foe's turn.

The rules (`catch_rule`), whose numbers a generation may change ([Choose a generation's rules](Choose-a-generation)):

| Rule | The species' rate, times |
|---|---|
| `dive` | 3.5 when fishing or surfing |
| `dusk` | 3.5 in a cave or at night |
| `fast` | 4 if the foe's base speed is 100 or more |
| `heavy` | added: −20 under 204.8 kg, +20, +30, +40 above 204.8, 307.2, 409.6 kg |
| `level` | 8, 4, 2 when the player's Pokémon's level is at least 4 times, 2 times, above the foe's |
| `love` | 8 against the same species of the other gender |
| `lure` | 3 when fishing |
| `moon` | 4 if the foe's form evolves with a Moon Stone |
| `nest` | up to 4 below level 30: `(41 − level) / 10` |
| `net` | 3 against Water and Bug types |
| `quick` | 5 on the first turn |
| `repeat` | 3 if the species was caught before |
| `timer` | `1 + turn × 1229 / 4096`, at most 4 |
| `dream` | 4 against a sleeping foe |
| `beast` | 5 against the config's `ultra_beasts`, 0.1 against others |

Any other ball works at 0.1 against an Ultra Beast. Fishing is an encounter brought by a rod of the `encounters` config's `rod_bites`; surfing, a cave and night are the `battle` config's `surfing_condition`, `cave_condition` (empty: never) and `night_condition` (`time:night`), story conditions such as `on:encounter=cave` (see [Set story flags](Set-story-flags)).

## Mega Evolution

A Pokémon Mega Evolves with the stone it holds: its form's `evolutions` hold an entry whose condition is `{"type": "mega", "value": "<the stone's id>"}`, its `form` the Mega form (Studio's Mega forms are form 30). Its trainer's bag must hold an item whose `data` has `"allows_mega": true` (a Mega Bracelet); the player asks for it on the moves (`mega_action`), a trainer's AI from level 4 does it whenever it can. Once a battle for each trainer; its words are `wg.battle.mega.reacting`, `wg.battle.mega.wish` (no stone: the `battle` config's `mega_moves`) and `wg.battle.mega.evolved`, its sound the `mega_evolve` role (see [Tune battles](Tune-battles)).

## A kind of your own

A Poké Flute that wakes the Pokémon on the field:

```gdscript
func _ready() -> void:
	Wildgrass.battles.add_item_use(&"flute", {"refusal": _flute_refusal, "use": _flute, "active": true})


func _flute_refusal(_battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return "" if battler.status == &"sleep" else "wg.bag.no_effect"


func _flute(battle: WgBattle, battler: WgBattler, _item: WgItem, _move: int) -> bool:
	battle.cure(battler, true)
	return true
```

`add_item_use(kind, use)` takes:

| Key | Meaning |
|---|---|
| `refusal` | `func(battle, battler, item) -> String`: `""` if it can be used on that battler, else a text key said |
| `use` | `func(battle, battler, item, move: int) -> bool`: does it; true if it did something; `move` is the move chosen, or -1 |
| `move` | `true`: asks a move first (PP) |
| `active` | `true`: on the Pokémon on the field, no Pokémon asked |

A kind of yours replaces the engine's of the same name. `item_use_of(kind)` returns what is registered.

## A ball rule of your own

A Feather Ball, four times better against Flying types: `data` `{"catch_rate": 1.0, "catch_rule": "feather"}`, and

```gdscript
func _ready() -> void:
	Wildgrass.battles.add_catch_rule(&"feather", _feather)


func _feather(_battle: WgBattle, target: WgBattler, _ball: WgItem, rate: float) -> float:
	return rate * (4.0 if target.has_type(&"flying") else 1.0)
```

The rule gets the species' rate and returns it changed. `catch_rules()` returns every rule.

## See also

- [Add an item](Add-an-item): the item's fields.
- [Make an item usable](Make-an-item-usable): out of battle.
- [Start a wild battle](Start-a-wild-battle): the welcome of a caught Pokémon.
- [Tune battles](Tune-battles): every field of the `battle` config.
