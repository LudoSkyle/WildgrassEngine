This page covers what a move does once used: the procedure its `effect` names, the procedures the engine has, and how to write and register your own.

> **Example:** your game has Facade, twice as strong while its user is burnt, poisoned or paralysed. The engine has no procedure for it: you write one in a few lines and name it in the move's `effect`.

## Principle

A move's `effect` (a `WgMove` field, see [Add a move](Add-a-move)) names its **procedure**: a script extending `WgMoveProcedure` that plays the move once it is used. Empty means `basic`.

- The battle has already checked that the user can act, used its PP and said "… used …!" (the procedure's `say_used()`: Bide says its own words). The procedure does the rest.
- A procedure the engine does not have is logged once (channel `battle`): a move with power then hits as `basic`, one without fails ("But it failed!").
- `Wildgrass.battles.register_procedure(name, script)` adds a procedure, or replaces one of the engine's: a game's wins. `procedure_for(move)` returns the one a move plays; `WgBattlesService.PROCEDURES` lists the engine's, with the `PROCEDURES` of `more_procedures.gd` (design 41 from batch 17 on).
- A move calling another (Metronome, Mirror Move…) plays it by `call_move(battle, user, called, used_line)` of `procedures/calling.gd`: no PP, nothing stopping it, a target drawn (a foe if it may), remembered before its caller, `used_line` (a key given `{move}`) said in place of "used".
- One procedure object is made per name and shared by every move and every battle: keep nothing in its variables. What must last goes on a battler (an effect, see [Write an ability or item effect](Write-an-ability-or-item-effect)).

How `proceed()` plays a move on its targets, any link able to stop the rest:

0. `usable()` false: "But it failed!" before any target is reached (Last Resort till its user used its other moves).
1. **Reach** each target (`reach()`): its types' immunity (`is_immune`) or an ability's (Levitate), then what keeps the move off (Protect), then accuracy (`chance_of_hit`). A target missed is told why.
2. None reached: `on_failure(reason)`, and the move failed.
3. `deal_damage()` on those reached; false stops here.
4. For each target, `effect_working()`: does the added effect happen (`basic` draws the move's `effect_chance`, 0: always; with `sure_effect`, no draw)?
5. On those it works on: `deal_status()` (the move's `statuses`), `deal_stats()` (its `stat_changes`), then `deal_effect()` (its own).

## Where things go

| What | Where | Format |
|---|---|---|
| Your procedures | `res://battle/procedures/<name>.gd` (any folder) | a script extending `WgMoveProcedure` or a built-in one |
| Registering them | your game's start (an `engine_ready` hook, your first scene) | GDScript |
| The move that uses one | `res://moves/<id>.tres`, its `effect` | `WgMove` |
| Its words | your translations | your own keys |

## Steps

1. **Write the procedure.** Most moves deal damage first: extend the engine's `basic` and change one hook. Save as `res://battle/procedures/facade.gd`:

   ```gdscript
   ## Facade: twice the power while its user is burnt, poisoned or paralysed.
   extends "res://addons/wildgrass/battle/procedures/basic.gd"


   func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
   	var power := super(battle, user, target, move)
   	return power * 2 if user.status in [&"burn", &"poison", &"toxic", &"paralysis"] else power
   ```

2. **Register it** once, as the game starts:

   ```gdscript
   Wildgrass.battles.register_procedure(&"facade", preload("res://battle/procedures/facade.gd"))
   ```

3. **Name it in the move.** Open `res://moves/facade.tres`, set `effect` to `facade`.

A move with an effect of its own overrides `deal_effect()`. Pay Day scatters coins the player picks up after a wild battle (`battle.prize` goes to the bag; a trainer's battle sets its own prize at its end):

```gdscript
## Pay Day: coins scatter, picked up after the battle.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	battle.prize += 5 * user.level
	battle.say("move.pay_day.coins")
	return true
```

## The hooks of a procedure

| Hook | Returns | Default (`WgMoveProcedure`) |
|---|---|---|
| `proceed(battle, user, move, targets)` | true if it reached a target | the chain above |
| `usable(battle, user, move)` | false if it fails before reaching anyone; call `super` to keep the tests every move has | a move of its first turn out, a move of one species |
| `refusal(battle, user, move)` | what is said when the player tries to choose a move that can't be (Stuff Cheeks with no berry); the AI never picks it | `[]`: it can be chosen |
| `played_move(battle, user, move)` | the move played: itself, or a changed copy (Weather Ball's type) | the move |
| `reach(battle, user, target, move)` | `""` if reached, else `immunity`, `blocked` or `accuracy` | immunity, blocking, accuracy |
| `is_immune(battle, user, target, move)` | true if it cannot touch the target | a type factor of 0 (not a status move) |
| `chance_of_hit(battle, user, target, move)` | the chance in 100; `-1`: cannot miss | accuracy and stages |
| `power_of(battle, user, target, move)` | its power on that target | the move's `power` |
| `damage_of(battle, user, target, move, critical)` | its damage | the damage formula |
| `type_factors_of(battle, user, target, move)` | how hard it hits each of the target's types | the type chart |
| `effectiveness_of(battle, user, target, move)` | the product of those | |
| `is_critical(battle, user, target, move)` | a critical hit | drawn by its stage |
| `say_used(battle, user, move)` | | "{pokemon} used {move}!" (`wg.battle.used`), before the targets are looked at |
| `prepare(battle, user, move)` | | nothing; asked at the start of the turn, before any action, of each move to be used (Focus Punch, Beak Blast and Shell Trap get ready) |
| `on_failure(battle, user, move, targets, reason)` | | nothing |
| `on_reached(battle, user, move, reached)` | | nothing; the targets it reached are known, its animation not played yet |
| `deal_damage(battle, user, move, targets)` | false stops the chain | nothing (a status move) |
| `effect_working(battle, user, move, targets)` | its added effect happens | always |
| `deal_status(battle, user, move, targets)` | false stops | one of the move's `statuses` on each target |
| `deal_stats(battle, user, move, targets)` | false stops | the move's `stat_changes` |
| `deal_effect(battle, user, move, targets)` | | nothing |
| `hit(battle, user, move, target, told)` | the HP lost | one blow: critical hit drawn, damage, words, faint |
| `status_targets(user, targets)`, `stat_targets(user, targets)` | who gets the statuses, the stages | the targets |
| `has_added_effect(user, move)` | Sheer Force takes its effect off | statuses or stages of an attack |

A procedure whose `played_move` type no effect may change (Hidden Power's) sets `type_kept = true` in its `_init()`. In the same way, a `basic` whose added effect is sure (Thief, Knock Off) sets `sure_effect = true`, and one no protection keeps off (Feint) sets `goes_past_protection = true`.

`on_failure`'s `reason` is `usable_by_user` (the user could not move), `no_target`, `immunity`, `blocked` or `accuracy`.

The turn's actions left are changed through `res://addons/wildgrass/battle/battle_order.gd`: `play_next(battle, battler)`, `play_last(battle, battler)`, `add_next(battle, battler, slot, side, position)` (its move used again, as chosen), `queued_move(battle, battler)`, `switching(battle, battler)`.

What a procedure uses on the battle: `battle.say(key, values, about)` (a message; with `about`, its key gets `.wild` or `.foe` for the foe's side), `battle.hurt(battler, amount)`, `battle.cure(battler)`, `battle.each_effects(battlers)`, `battle.random` (draws), `battle.config` (the `battle` config). On a battler: `hp`, `max_hp`, `status`, `stages`, `types`, `has_type()`, `effect(name)`, `add_effect()`, `name()`. See [Drive a battle in code](Drive-a-battle-in-code).

To give HP back, go through `res://addons/wildgrass/battle/battle_health.gd`, never `hp` itself: `heal(battle, battler, amount)` heals, or says "…was prevented from healing due to Heal Block!" under Heal Block; a heal that stays silent when refused asks `can_heal(battle, battler)` first. The bag's items and Regenerator pass `blockable` false, as Heal Block never refuses them. Every heal of a battle goes through this one gate.

## How a trainer weighs it

A trainer's AI weighs each move (see [Add a trainer](Add-a-trainer)). Its power and effectiveness come from your procedure's `power_of()` and `effectiveness_of()`, so Facade above needs nothing more. A move whose worth is elsewhere gets a weighing of its own, from an AI level:

```gdscript
func _ready() -> void:
	Wildgrass.battles.register_ai_weighing(&"pay_day", {"weigh": _weigh_pay_day}, 3)


## A trainer has no use for Pay Day's coins: weighed as half a blow.
func _weigh_pay_day(
	_battle: WgBattle, _move: WgMove, _user: WgBattler, _target: WgBattler
) -> float:
	return 0.5
```

| Key | Default | Meaning |
|---|---|---|
| `weigh` | its Attack against the target's Defense | `func(battle, move, user, target) -> float`, multiplied into the move's weight |
| `effectiveness` | `true` | false: the type effectiveness is left out (your `weigh` counts it) |
| `power` | `true` | false: the power is left out |
| `always` | `false` | true: it counts below the level that sees `kind` (3 by default) |

The level is the lowest AI level that uses it; another weighing of the same procedure from a higher level wins from there. Registering one again for the same level replaces it; `{}` takes it away. The engine weighs its own procedures this way where the reference does: healing (Roost, Healing Wish and Lunar Dance included), Rest, Heal Bell, Reflect, weather, terrain, the moves striking many blows (`multi_hit`, `2hits`, `3hits`, Population Bomb…), Endeavor, Fake Out, Last Resort, Belch, Transform; the effects that do not add up (Mean Look, Foresight, Disable, Aqua Ring, Encore, Taunt, Torment, Embargo, Yawn, Leech Seed, Ingrain, Miracle Eye, Magnet Rise, Focus Energy) and the side ones (Safeguard, Lucky Chant, Mist, Tailwind, Stealth Rock, Sticky Web, Spikes and Toxic Spikes at their most layers), low once in place; and the moves that read sleep (Sleep Talk, Snore, Dream Eater, Nightmare), by the turns slept. It also weighs low, where the reference does not, a Clangorous Soul, Fillet Away, Stuff Cheeks, Steel Roller, No Retreat, Octolock, Shed Tail or Revival Blessing that would fail, and Life Dew and Jungle Healing by the HP they would give back. `Wildgrass.battles.ai_weighing_of(procedure, level)` returns the one in use, `{}` for none.

A trainer's AI never picks a move whose procedure the engine does not have (`Wildgrass.battles.has_procedure(name)`).

## The engine's procedures

| `effect` | What it does |
|---|---|
| `basic` | damage, then its added effect drawn on `effect_chance` |
| `stat`, `status` | no damage; the move's statuses and stages on its targets |
| `self_stat`, `self_status` | as `basic`, its stages or its status on its user; Howl's on its allies too, not a Soundproof |
| `struggle` | `basic`, the user loses max HP / `struggle_recoil`, a Magic Guard too |
| `multi_hit` | 2 to 5 blows, drawn from `multi_hit_counts`; Twineedle's added effect drawn after each |
| `2hits`, `3hits` | two blows, three |
| `scale_shot` | `multi_hit`, its stages on its user, once |
| `double_iron_bash` | two blows; ×2 power and sure to hit against a Minimized target |
| `water_shuriken` | `multi_hit`, its power and blows set by its user's form (`form_moves`) |
| `population_bomb` | up to ten blows, each after the first drawing its accuracy (not with Skill Link or the Loaded Dice) |
| `triple_arrows` | `basic`, its status drawn at 30 %, its stages at 50 %, apart |
| `recoil` | `basic`, the user loses damage / `recoil_factors` (else `recoil_factor`); Mind Blown, half its max HP, hit or kept off, and Damp stops it |
| `steel_beam` | the user loses half its max HP, hit or missed |
| `absorb` | `basic`, the user gets back damage / `drain_factors` (else `drain_factor`) |
| `dream_eater` | `absorb`, but a target not asleep is not affected |
| `stomp` | ×2 power and sure to hit against a Minimized target |
| `facade` | ×2 power from a user burnt, paralysed or poisoned |
| `brine` | ×2 power on a target at half its HP or less |
| `venoshock` | ×2 power on a target poisoned |
| `hex` | ×2 power on a target with a status, ×2 damage on Comatose |
| `infernal_parade` | ×2 power on a target with a status |
| `bitter_malice` | `basic` |
| `grav_apple` | ×1.5 power under Gravity |
| `super_duper_effective` | ×1.33 damage when super effective |
| `genies_storm` | `basic`, sure to hit in rain |
| `terrain_boosting` | ×1.5 power on its terrain (Psyblade: Electric Terrain) |
| `terrain_pulse` | the terrain's type; ×2 power from a user it reaches |
| `expanding_force` | from a user a Psychic Terrain reaches, ×1.5 power on every foe next to it |
| `rising_voltage` | ×2 power on a target an Electric Terrain reaches |
| `grassy_glide` | priority + 1 from a user a Grassy Terrain reaches |
| `last_respects` | its power once more for each time a Pokémon of the user's party fainted, 101 times at most |
| `lash_out` | ×2 power when a stat of the user fell this turn |
| `burning_jealousy`, `alluring_voice` | burns, or confuses, the targets a stat of which rose this turn |
| `fishious_rend` | ×2 power on a target that has not acted this turn |
| `make_it_rain` | `self_stat`, then Pay Day's coins for each target it hurt |
| `body_press` | hits with the user's Defense and its stages |
| `shell_side_arm` | physical, with contact, or special: the harder on the target |
| `dragon_darts` | two blows, one on each of two foes; both on the one left |
| `fickle_beam` | 30 %: ×2 power, said |
| `poltergeist` | fails on a target with no item that works; names it |
| `gigaton_hammer` | can't be chosen twice in a row |
| `glaive_rush` | till its next move, blows on the user can't miss and hurt twice |
| `ivy_cudgel` | the type of the mask held (`mask_types`), else its own |
| `raging_bull` | `brick_break`, its type by the user's form (`form_moves`) |
| `aura_wheel` | Morpeko's alone, `self_stat`, its type by the user's form (`form_moves`) |
| `smelling_salt` | ×2 power on a paralysed target, then cures it |
| `wakeup_slap` | ×2 power on a target asleep, then wakes it |
| `electro_ball` | power by how many times faster the user is: 150, 120, 80, 60 or 40 |
| `gyro_ball` | power 25 × the target's Speed / the user's, from 1 to 150 |
| `return` | power = friendship / 2.5, at least 1 |
| `frustration` | power = (255 − friendship) / 2.5, at least 1 |
| `acrobatics` | ×2 power from a user holding nothing, or a gem it uses up |
| `revenge`, `avalanche` | ×2 power on a target that hurt the user this turn |
| `assurance` | ×2 power on a target that lost HP this turn |
| `payback` | ×2 power on a target that already acted this turn |
| `retaliate` | ×2 power when one of the user's team fainted last turn |
| `stomping_tantrum` | ×2 power after the user's last use failed |
| `last_resort` | fails till the user used each of its other moves |
| `fusion_flare`, `fusion_bolt` | ×2 power right after the other this turn |
| `fury_cutter` | power ×2 with each success in a row, 160 at most |
| `echo` | Echoed Voice: +40 power for each turn in a row it was used, 200 at most |
| `rage` | the user's Attack +1 on each blow it takes while its last success is Rage |
| `psywave` | damage = the user's level × 51 to 150 %, drawn |
| `endeavor` | the target down to the user's HP; fails if it has no more |
| `final_gambit` | the user faints, then the target loses the HP it had |
| `trump_card` | power by the PP left (200 at 0 … 40 from 4), can't miss |
| `magnitude` | a magnitude of 4 to 10 drawn, said, its power 10 to 150 |
| `triple_kick` | three kicks of power ×1, ×2, ×3, each after the first drawing its accuracy |
| `present` | power 40, 80 or 120 drawn, else heals a quarter of the target's max HP |
| `judgment`, `multi_attack` | the type of the held plate or memory (`plate_types`, `memory_types`), else Normal |
| `revelation_dance` | the user's first type |
| `natural_gift` | the type and power of the held berry, which it uses up; fails with none |
| `techno_blast` | Genesect's alone, the type of the drive that works (`drive_types`) |
| `foul_play` | hits with the target's Attack and its stages |
| `photon_geyser` | physical when the user's Attack beats its Special Attack; past abilities |
| `flying_press` | Flying's factor too; ×2 power and sure to hit against a Minimized target |
| `fell_stinger` | the user's Attack +3 for each target its blow made faint |
| `flame_burst` | each ally next to the target loses 1/16 of its max HP |
| `relic_song` | Meloetta turns form, Aria to Pirouette and back |
| `tri_attack` | `basic`: one of its statuses drawn by their chances (Studio's data fixed to a burn, paralysis or a freeze, 20 %) |
| `snore` | fails from a user not acting asleep (`acts_asleep()`) |
| `sucker_punch` | fails when every target plans no damaging move |
| `synchronoise` | fails when no target shares its user's type; hits only those that do |
| `fake_out` | `basic`, in `FIRST_TURN_ONLY` |
| `burn_up` | fails from a user not of its type, then takes that type off it (`set_types()`) |
| `feint`, `hyperspace_hole` | past every protection (`goes_past_protection`), then lifts it; Feint at 50 on a target that protected itself |
| `throat_chop` | the target can't use a sound move for two turns |
| `core_enforcer` | suppresses the ability of a target that played this turn |
| `spectral_thief` | takes the target's raised stages, then hits |
| `knock_off` | ×1.5 on an item it can take, then knocks it off |
| `incinerate` | burns a berry or a gem up before its blow |
| `pollen_puff` | hurts a foe; heals an ally by half, with no blow |
| `sparkling_aria` | cures the burn of those it hits |
| `plasma_fists` | Ion Deluge till the turn ends: Normal moves turn Electric |
| `secret_power` | 30 %: the battle's place's effect (`secret_power_effects`) |
| `fling` | the held item's `fling_power`, the item thrown; its status (`fling_statuses`), berry or `on_flung()` on the target |
| `bestow` | gives the user's item to a target holding none |
| `recycle` | its user holds its `used_up_item` again |
| `belch` | fails till its user ate a berry (`ate_berry`) |
| `rollout`, `ice_ball` | five turns forced, each blow doubling the next; once more after Defense Curl |
| `uproar` | three turns forced; wakes every Pokémon and keeps them awake three turns |
| `bide` | three turns forced; the third deals twice the HP lost to moves since the first |
| `pursuit` | first and doubled against a Pokémon switching out |
| `round` | doubled after an ally's Round this turn; its allies' Rounds play next |
| `after_you`, `quash` | its target's move played next, or last |
| `instruct` | its target uses its last move again at once (`calling.instruct_excluded`) |
| `counter`, `mirror_coat`, `metal_burst` | hits back the last foe whose physical (special, any) move took HP from the user this turn: twice (1.5 times) the HP lost |
| `destiny_bond` | a foe's move knocking its user out knocks that foe out too |
| `focus_punch` | focuses at the start of the turn; fails once its user lost HP this turn |
| `beak_blast` | heats up at the start of the turn; a contact move on its user burns the attacker |
| `shell_trap` | set at the start of the turn; a foe's physical blow sets it off, played next, else it fails |
| `metronome` | calls a move drawn from the data, "Waggling a finger let it use {move}!" (`calling.metronome_excluded`) |
| `assist` | calls a move of another of its party (`calling.assist_excluded`) |
| `sleep_talk` | while its user acts asleep, calls one of its own moves (`calling.sleep_talk_excluded`) |
| `nature_power` | calls the battle's place's move, "Nature Power turned into {move}!" (`calling.nature_power_moves`) |
| `me_first` | uses first the move its target is to use, 1.5 times its damage, sure to hit (`calling.me_first_excluded`) |
| `mimic` | its slot becomes its target's last move, 5 PP, till it leaves the field (`calling.mimic_excluded`) |
| `sketch` | its slot becomes its target's last move for good, full PP (`calling.sketch_excluded`) |
| `spite` | its target's last move loses `spite_pp` PP |
| `grudge` | a move knocking its user out loses all its PP; ends as its user tries a move |
| `encore` | its target can use only its last move for `encore_turns` turns; its move left this turn becomes it (`encore_excluded`) |
| `torment` | its target can't use the same move twice in a row till it leaves |
| `imprison` | its user's foes can't use a move it knows till it leaves |
| `snatch` | for the turn, its user steals and plays the next `snatchable` move another uses |
| `magic_coat` | for the turn, its user sends back the `reflectable` status moves reaching it |
| `camouflage` | its user takes the battle's place's type alone (`camouflage_types`) |
| `change_type` | Soak, Magic Powder: its target takes the move's type alone till it leaves |
| `conversion` | its user takes its first move's type |
| `conversion2` | its user takes a type resisting its target's last move |
| `reflect_type` | its user takes its target's types |
| `entrainment` | its target takes its user's ability till it leaves |
| `simple_beam`, `worry_seed` | its target's ability becomes Simple, Insomnia |
| `role_play` | its user takes its target's ability |
| `skill_swap` | its user and its target swap abilities |
| `power_split`, `guard_split` | its user's and its target's Attack and Sp. Atk, or Defense and Sp. Def, averaged till they leave |
| `speed_swap` | its user's and its target's Speeds swapped |
| `power_trick` | its user's Attack and Defense swapped, back if used again |
| `power_swap`, `guard_swap`, `heart_swap` | its user's and its target's stages swapped: Attack and Sp. Atk, Defense and Sp. Def, all |
| `psych_up` | its user takes its target's stages and Focus Energy |
| `topsy_turvy` | its target's stages turned the other way |
| `charge` | its user's Electric moves at twice their power till the end of the next turn |
| `focus_energy` | its user's critical stage +2 till it leaves |
| `minimize` | Stomp and its kind deal its user twice their damage and never miss it |
| `autotomize` | its user 100 kg lighter if its Speed rose |
| `acupressure` | a stage drawn among those that can rise, +2 |
| `bellydrum` | its user loses half its HP, its Attack maximized |
| `captivate` | only on a target of the other gender |
| `toxic_thread` | fails only on a target it can neither slow nor poison |
| `gravity` | 5 turns: everyone grounded, 5/3 accuracy, the `gravity` moves refused; fails while on |
| `trick_room` | 5 turns: the slower moves first; used again, it ends |
| `wonder_room` | 5 turns: Defense and Sp. Def swapped for those on the field; used again, it ends |
| `ion_deluge` | Normal moves Electric for the turn; fails while on |
| `tailwind` | its side's Speed doubled for 4 turns; fails while on |
| `lucky_chant` | no critical hit on its side for 5 turns; fails unsaid while on |
| `mist` | its side's stats kept from falling for 5 turns; fails while on |
| `crafty_shield` | its side's Pokémon guarded from status moves for the turn |
| `wish` | half its user's max HP to its place at the end of the next turn |
| `healing_wish` | its user faints; the next in its place gets all its HP and is cured |
| `lunar_dance` | as `healing_wish`, its PP back too |
| `roost` | `heal`, its user's Flying type gone for the turn |
| `shore_up` | `heal`, two thirds in a sandstorm |
| `floral_healing` | `heal`, two thirds on Grassy Terrain |
| `purify` | cures its target's status, then heals its user half its max HP |
| `stockpile` | one more (three at most), its user's Defense and Special Defense raised |
| `split_up` | Spit Up: 100 power for each one stockpiled, then used up |
| `swallow` | heals a quarter, a half or all for one, two or three stockpiled, then used up |
| `ingrain` | its user rooted: 1/16 back each turn, held in, on the ground |
| `nightmare` | a sleeping target loses a quarter at each end of turn |
| `telekinesis` | its target floats for 3 turns, and can't be missed |
| `miracle_eye` | as `foresight`, Psychic moves hitting its Dark type |
| `electrify` | its target's moves Electric this turn |
| `powder` | its target's Fire move explodes this turn, a quarter of its HP lost |
| `pain_split` | its user's and its target's HP shared on average |
| `psycho_shift` | its user's status moved to its target |
| `memento` | its stages, then its user faints |
| `strength_sap` | its stage, then its user drains its target's Attack |
| `venom_drench` | Attack, Special Attack and Speed down on a poisoned target |
| `gear_up` | Attack and Special Attack up on its side's Plus and Minus |
| `magnetic_flux` | Defense and Special Defense up on its side's Plus and Minus |
| `flower_shield` | Defense up on the Grass types it reaches |
| `rototiller` | its stages on the Grass types on the ground |
| `teleport` | its user flees a wild battle, switches in a trainer's |
| `beat_up` | a blow from each of its side standing, its base Attack / 10 + 5 |
| `parting_shot` | its stages, then its user leaves if one could land |
| `glitzy_glow`, `baddy_bad` | hits, then Light Screen or Reflect on its user's side |
| `stone_axe`, `ceaseless_edge` | hits, then Stealth Rock or a layer of Spikes on its target's side |
| `freezy_frost` | hits, then every stage on the field is reset |
| `sappy_seed` | hits, then seeds its target as Leech Seed |
| `sparkly_swirl` | hits, then cures its user's party and its allies on the field |
| `ice_spinner`, `steel_roller` | hits, then ends the terrain; Steel Roller fails with none |
| `eerie_spell` | hits, then its target's last move loses 3 PP |
| `upper_hand` | hits a foe about to use a damaging move of priority 1 to 3, else fails |
| `clear_smog` | hits, then resets its target's stages |
| `do_nothing` | nothing, unsaid (Celebrate still congratulates) |
| `clangorous_soul`, `fillet_away` | its stages, for a third or half its user's HP |
| `take_heart` | its stages, then its user is cured |
| `life_dew`, `jungle_healing` | `heal`, a quarter, its user and its allies; Jungle Healing cures them too |
| `stuff_cheeks` | its user eats its berry, then its Defense up 2; can't be chosen without one |
| `teatime` | everyone on the field eats their berry |
| `corrosive_gas` | those around lose their item till the battle ends |
| `doodle` | its user and its allies take its target's ability |
| `dragon_cheer` | its allies' critical stage +1, a Dragon type's +2 |
| `order_up` | `basic`, then its user's Attack, Defense or Speed +1 by its commander's form (Commander) |
| `jaw_lock` | hits, then its user and its target can't leave while both stand |
| `no_retreat` | its stages, then its user can't leave; fails once so held |
| `octolock` | its target can't leave, its Defense and Special Defense down 1 each turn |
| `salt_cure` | hits, then its target loses 1/8 of its HP each turn, 1/4 of Water or Steel |
| `syrup_bomb` | hits, then its target's Speed goes down 1 for 3 turns |
| `tar_shot` | its stages, then the Fire type hits its target twice as hard |
| `shed_tail` | for half its HP, its user leaves a doll to the one coming in |
| `revival_blessing` | a fainted one of its trainer's back with half its HP |
| `a_fang` | `basic`, its status or a flinch (`fang_apart`) |
| `full_crit` | always a critical hit |
| `sacred_sword` | ignores the target's defense stages and evasion |
| `psyshock`, `custom_stats_based` | special, hits the Defense |
| `false_swipe` | leaves the target 1 HP |
| `fixed_damage` | `fixed_damages` of the move (Sonic Boom 20, Dragon Rage 40), else 1 |
| `hp_eq_level` | damage equal to the user's level |
| `super_fang` | half the target's HP |
| `ohko` | a one-hit KO; chance: level difference + `ohko_chance`, 10 less for Sheer Cold from a user not of the Ice type |
| `flail` | power by the user's HP left in 48ths: 20 to 200 |
| `eruption` | power times the user's HP share |
| `wring_out` | 120 times the target's HP share |
| `hard_press` | 100 times the target's HP share |
| `low_kick` | power by the target's weight |
| `heavy_slam` | power by the target's weight over the user's |
| `stored_power` | +20 a stage the user raised (Punishment: the target's) |
| `jump_kick` | the user crashes for half its max HP when it misses |
| `explosion` | `basic`, then the user faints |
| `misty_explosion` | `explosion`, ×1.5 power on a Misty Terrain |
| `2turns` | charges a turn (`charge_stages`, out of reach for `out_of_reach_moves`), hits the next |
| `solar_beam` | `2turns`, at once in harsh sunlight, half power in rain, sand, hail, snow |
| `thunder`, `hurricane` | sure to hit in rain, 50 accuracy in harsh sunlight |
| `weather_ball` | type and power by the weather |
| `basic`, of the move `hydro_steam` | ×1.5 in harsh sunlight, not ×0.5 (`OWN_FACTORS` of `effects/weather.gd`, by the move's id) |
| `hidden_power` | the type the user's IVs make, which no effect changes |
| `growth` | its stats up, two stages in harsh sunlight |
| `reload` | the user recharges next turn |
| `outrage`, `thrash` | 2 or 3 turns (`rampage_turns`), then the user is confused |
| `future_sight` | hits the target's place two turns later (`future_turns`) |
| `protect` | protects the user this turn (Protect, Detect, Endure, Spiky Shield, King's Shield…) |
| `bind` | binds the target for `bind_turns`, `1 / bind_part` each turn (a Binding Band, a Grip Claw held: `binding_band_part`, `grip_claw_turns`) |
| `cantflee` | the target can neither run nor switch out; Fairy Lock: no one can, during the next turn |
| `smack_down` | grounds the target, a Flying type or a Levitate |
| `foresight` | Normal and Fighting moves hit the target's Ghost type |
| `disable` | the target's last move tried is refused for 4 turns; fails if none, already disabled, or a move the target doesn't know (Struggle) |
| `heal_block` | each target heals nothing for 5 turns and can't use its moves flagged `heal`; a second use renews the turns |
| `psychic_noise` | `basic`, then each target it hurt is under Heal Block for 2 turns, one under it already keeping the longer; an Aroma Veil, its own or an ally's, keeps it off |
| `leech_seed` | seeds each target, not a Grass type, one seeded already or one behind a doll; at each end of turn the seed drains 1/8 of its holder's max HP for the seeder, or the one on its place |
| `attract` | its target, of the other gender and not in love already, falls in love with its user: half the time, it can't use a move aimed at it; over as the loved one leaves; a Destiny Knot gives the user the same love |
| `taunt` | its target, not taunted already, can't use a status move for 3 turns, 4 if it acted already this turn |
| `rest` | its user, not at full HP nor kept awake, falls asleep for two turns, its status before replaced, all its HP back |
| `yawn` | its target, without a status nor drowsy, grows drowsy and falls asleep at the end of the next turn |
| `payday` | `basic`; once it hurt a target, its doll not taking the blow, a Pokémon of the player's party scatters its level × 5 in coins, paid as the battle ends: with a trainer's money, or picked up after a wild battle won, its foe fled or caught |
| `happy_hour` | whoever uses it, a trainer's money won is doubled till the battle ends, not the coins picked up after a wild battle; used while it is on, nothing more |
| `substitute` | its user trades a quarter of its max HP for a doll taking the others' blows and keeping off their statuses, stat changes and item thefts (an Infiltrator's moves go past it, but for its thefts: `meets()` of `effects/substitute.gd`); fails at a quarter of its HP or less, or with a doll already |
| `ally_switch` | its user and the one ally next to it change places (Ally Switch); fails with none, or two (a triple's middle); in a row, drawn as Protect |
| `follow_me` | in a double, draws the foes' moves on one to the user this turn (Follow Me, Rage Powder), to the target (Spotlight); fails one against one |
| `helping_hand` | in a double, the ally's moves have 1.5 times their power this turn; fails one against one |
| `mirror_move` | uses the target's last move (Mirror Move) or the last one used in the battle, its user's own included (Copycat) |
| `heal` | the target gets back half its max HP; three quarters from Heal Pulse of a Mega Launcher |
| `heal_bell` | cures the party's statuses |
| `haze` | every stage back to 0, every Pokémon's on the field |
| `splash` | "But nothing happened!"; Celebrate: "Congratulations, {player}!" |
| `add_type` | adds a type to the target (Trick-or-Treat, Forest's Curse) |
| `reflect` | Reflect, Light Screen, Aurora Veil on the user's side (`wall_turns`) |
| `aqua_ring` | Aqua Ring on the user: 1/16 of its max HP back at each end of turn |
| `perish_song` | every Pokémon on the field, its user too, faints at the fourth end of turn |
| `lock_on`, `mind_reader` | Lock-On, Mind Reader: the user's moves can't miss its target till the end of the next turn |
| `laser_focus` | Laser Focus: the user's moves are critical hits till the end of the next turn |
| `curse` | Curse: from a Ghost type, half the user's HP for a curse taking a quarter of the target's at each end of turn; else Speed −1, Attack and Defense +1 |
| `magnet_rise` | Magnet Rise: the user floats five turns, Ground moves not affecting it |
| `sky_drop` | Sky Drop: carries its target up, both out of reach, then frees and hits it the next turn |
| `safe_guard` | Safeguard on the user's side for 5 turns: no status given to it but by oneself |
| `brick_break` | breaks the target's walls, then hits |
| `thing_sport` | Mud Sport, Water Sport (`sport_turns`, `sport_factor`) |
| `weather` | starts its weather (`weather_turns`); a move whose id is [a weather of your own](Write-an-ability-or-item-effect#a-weather-of-your-own) starts that one |
| `chilly_reception` | starts snow, then its user leaves |
| `heal_weather` | heals by the weather (`heal_weather_*_part`) |
| `terrain` | starts its terrain (`terrain_turns`) |
| `pledge` | in a double, two Pledges of different kinds join: the first waits, the second hits at 150 and leaves a rainbow, a sea of fire or a swamp for 4 turns; alone, a plain hit |
| `u_turn` | `basic`, then the user switches out |
| `baton_pass` | the user switches out, even held; the one coming takes its stages, its confusion and the effects that pass (`on_baton_pass()`); fails with no one to come |
| `roar`, `dragon_tail` | the target is dragged out; a lone wild Pokémon is blown away (Roar and Whirlwind from either side); none with Suction Cups or Ingrain |
| `thief` | takes the target's item |
| `trick` | swaps items |
| `pluck` | eats the target's berry |
| `spike` | lays a layer of spikes on the foes' side |
| `toxic_spike` | lays a layer of poison spikes on the foes' side |
| `stealth_rock` | lays pointed stones on the foes' side |
| `sticky_web` | lays a sticky web on the foes' side |
| `rapid_spin` | damage, then frees its user from a bind and Leech Seed, and takes the hazards off its side |
| `defog` | its stages, then lifts the fog, frees its user as `rapid_spin`, takes the hazards off each side and the walls, Mist and Safeguard off its targets' side |
| `court_change` | swaps the effects on the two sides, each taking its new side |
| `gastro_acid` | suppresses each target's ability until it leaves the field; not one already suppressed nor one of `UNCHANGEABLE` |
| `embargo` | for 5 turns its target's item works not and no item of the bag is used on it; fails on one already under it |
| `magic_room` | once per use, for 5 turns no held item works on the field; used while it is on, it ends it |
| `tidy_up` | its stages, then takes off each Pokémon on the field what `rapid_spin` would and its doll, and the hazards off each side |

The numbers in the table are fields of the `battle` config (see [Tune battles](Tune-battles)).

## Check it

Play the move in a battle made in code and read its events (see [Drive a battle in code](Drive-a-battle-in-code)). A move whose procedure is unknown says so once in the log, channel `battle` (see [Read the log](Read-the-log)).

## See also

- [Add a move](Add-a-move): the move's fields (`statuses`, `stat_changes`, `effect_chance`, `flags`).
- [Write an ability or item effect](Write-an-ability-or-item-effect): effects that last on a battler.
- [Tune battles](Tune-battles): the numbers procedures read.
