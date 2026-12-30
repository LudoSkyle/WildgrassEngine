This page covers what abilities, held items, statuses and weathers do in battle: the effects the engine has, and how to write and register your own.

> **Example:** your game gives Mr. Mime the ability Filter, which softens super-effective hits, and sells a Black Belt that powers up Fighting moves. Neither is in the engine: each is a short script registered under the ability's or the item's id.

## Principle

Everything that changes a battle is an **effect** (`WgBattleEffect`): a status, confusion, the weather, a wall, an ability, a held item. The battle asks every effect at each moment of a turn through its **hooks** (below); each hook's default changes nothing, so an effect overrides only what it changes.

- An ability's effect is a `WgAbilityEffect`; a held item's, a `WgItemEffect`. Both extend `WgBattleEffect`.
- A held item works through `battler.active_item(battle)`: none while one of the field's effects (Magic Room) or of the battler's (Embargo) prevents it, or under Klutz (or a suppressed Klutz's ability back), else the item held. Read `held_item` only for what is held (stealing, trading, Mega Evolution, experience).
- They are found **by the ability's or the item's id**: `Wildgrass.battles.register_effect(&"ability", id, script)` or `register_effect(&"item", id, script)`. A game's wins over the engine's. A status or a weather of your own is a plain `WgBattleEffect`, registered as `&"status"` ([below](#a-status-of-your-own)) or `&"weather"` ([below](#a-weather-of-your-own)). Any other kind is logged, and registers nothing.
- The battle makes one for a battler when first asked, and again when its ability or item changes. It never counts down. Its `name` is the id, its `holder` the battler, its `current_battle` the battle.
- An ability or an item with neither an effect nor a rule below does nothing in battle.
- The battle also reads some abilities by their id, with no effect script: `adaptability`, `corrosion`, `damp`, `early_bird`, `heatproof`, `infiltrator`, `keen_eye`, `levitate`, `overcoat`, `prankster`, `sheer_force`, `sniper`, `honey_gather`, `long_reach`, `magic_guard`, `quick_feet`, `sticky_hold`, `heavy_metal`, `light_metal`, `no_guard`, `unaware`, `rock_head`, `scrappy`, `guts`, `stalwart`, `propeller_tail`, `klutz`, `gluttony`, `ripen`, `sand_force`, `sand_rush`, `sand_veil`, `ice_body`, `snow_cloak`, `illusion`, `skill_link`, `stall`.

## Where things go

| What | Where | Format |
|---|---|---|
| An ability's effect | `res://battle/abilities/<id>.gd` (any folder) | a script extending `WgAbilityEffect` |
| A held item's effect | `res://battle/items/<id>.gd` (any folder) | a script extending `WgItemEffect` |
| Registering them | your game's start | GDScript |
| Their words | your translations | your own keys |

## Steps

1. **Write the ability's effect.** Save as `res://battle/abilities/filter.gd`:

   ```gdscript
   ## Filter: super-effective moves hit its holder for 3/4 of their damage.
   extends WgAbilityEffect


   func mod3_multiplier(
   	_user: WgBattler, target: WgBattler, _move: WgMove, effectiveness: float
   ) -> float:
   	return 0.75 if target == holder and effectiveness > 1.0 else 1.0
   ```

2. **Write the item's effect.** Save as `res://battle/items/black_belt.gd`:

   ```gdscript
   ## Black Belt: its holder's Fighting moves at 1.2 times their power.
   extends WgItemEffect


   func base_power_multiplier(
   	user: WgBattler, _target: WgBattler, move: WgMove, _power: int
   ) -> float:
   	return 1.2 if user == holder and move.type == &"fighting" else 1.0
   ```

3. **Register them** once, as the game starts:

   ```gdscript
   Wildgrass.battles.register_effect(&"ability", &"filter", preload("res://battle/abilities/filter.gd"))
   Wildgrass.battles.register_effect(&"item", &"black_belt", preload("res://battle/items/black_belt.gd"))
   ```

4. **Give them out.** A Pokémon with the ability `filter` (its species' abilities, or `Wildgrass.pokemon.make()`'s `ability`) or holding `black_belt` now has them in battle.

An effect that speaks shows its banner first (the battler's name and the ability's or item's, on the battle screen), then its words:

```gdscript
## Pressure: says so as its holder comes onto the field.
extends WgAbilityEffect


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		show_banner(battle)
		battle.say("ability.pressure.said", {"pokemon": holder.name()}, holder)
```

`battle.say(key, values, about)` adds `.wild` or `.foe` to the key when `about` is on the foe's side: give your translations `ability.pressure.said`, `ability.pressure.said.wild` and `ability.pressure.said.foe`.

## A status of your own

A status beside poison, burn, paralysis, sleep and freeze: Fear, whose holder loses a sixteenth of its HP at each turn's end. A Pokémon has one status at a time, yours or the engine's.

1. **Write it.** Save as `res://battle/statuses/fear.gd`. It extends `WgBattleEffect`; an `_init()`, if you write one, takes no argument: the engine sets `name`, `holder` and `current_battle`.

   ```gdscript
   ## Fear: its holder loses a sixteenth of its HP at each turn's end.
   extends WgBattleEffect


   func on_end_turn_event(battle: WgBattle) -> void:
   	if holder.is_alive():
   		battle.say("status.fear.hurt", {"pokemon": holder.name()}, holder)
   		battle.hurt(holder, maxi(holder.max_hp / 16, 1))
   ```

2. **Register it** as the game starts:

   ```gdscript
   Wildgrass.battles.register_effect(&"status", &"fear", preload("res://battle/statuses/fear.gd"))
   ```

3. **Give it.** In a move's data, `statuses`: `[{"status": "fear", "chance": 100}]`, with the `status` effect for a status move, or with `effect_chance` for a damaging one ([Add a move](Add-a-move)). Safeguard, Misty Terrain, a doll and the abilities that keep any status off keep yours off too.
4. **Cure it.** Name it in an item's `statuses` ([Make an item work in battle](Make-an-item-work-in-battle)). Resting at a Pokémon Center cures it as any other.

It is saved with its Pokémon, and acts again at the next battle. It ends only when cured: to end it yourself, call `battle.cure(holder, true)` from one of its hooks (`true` says so). A status saved that your game no longer registers does nothing.

**Its words**, in your translations; the ones said in battle also exist with `.wild` and `.foe`:

| Key | Said or shown |
|---|---|
| `wg.battle.status.fear` | it is given (`{pokemon}`) |
| `wg.battle.cannot.fear` | a status move cannot give it: its target has a status already |
| `wg.battle.cured.fear` | it is cured in battle |
| `wg.use.cured.fear` | an item cured it out of battle |
| `wg.status.fear` | its short name: the battle's bar, the party, the summary |

A message without words shows its key; a short name without words shows `fear`. Either is logged once.

**What stays yours to do:**

- A type it never reaches: the engine keeps none off. Give it by a move effect of your own that checks the target's types first ([Write a move effect](Write-a-move-effect)).
- Its chance to be caught with: `catch_status_rates` of the `battle` config, 1 by default ([Tune battles](Tune-battles)).
- Its animation: a `fear` row in `statuses` of the animations' table plays as it is given ([Animate moves in battle](Animate-moves-in-battle)). Its tint: `tints` of the battle screen.
- The Studio look has a picture for the engine's statuses only: it shows no mark for yours in the party.

**Replacing one of the engine's.** Registered under `burn`, your script takes the place of the whole of the engine's effect: the damage at each turn's end, the physical damage halved, "already has a burn". What reads the status by its name goes on: Facade, Guts, Flare Boost, Water Veil, Sparkling Aria, its words, its tint, its catch rate, and the types it never reaches (Fire).

## A weather of your own

A weather beside rain, harsh sunlight, a sandstorm, hail, snow and fog: Ash, which hurts all but Fire types at each turn's end and strengthens Fire moves.

1. **Write it.** Save as `res://battle/weathers/ash.gd`. As a status, an `_init()` takes no argument; here `holder` is null, the weather being everyone's.

   ```gdscript
   ## Ash: Fire moves at 1.2 times their damage; all but Fire types lose a
   ## sixteenth of their HP at each turn's end.
   extends WgBattleEffect


   func mod1_multiplier(
   	_user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool
   ) -> float:
   	return 1.2 if move.type == &"fire" else 1.0


   func on_end_turn_event(battle: WgBattle) -> void:
   	for battler in battle.fighting():
   		if not battler.has_type(&"fire") and not battle.is_over():
   			battle.hurt(battler, maxi(battler.max_hp / 16, 1))
   ```

2. **Register it** as the game starts:

   ```gdscript
   Wildgrass.battles.register_effect(&"weather", &"ash", preload("res://battle/weathers/ash.gd"))
   ```

3. **Start it**, any of these ways:
   - **A move**: its id the weather's name (`ash`), its `effect` `weather` ([Add a move](Add-a-move)). The trainers' AI weighs it as Rain Dance.
   - **The map**: `category` `ash` on its weather ([Add weather](Add-weather)). It is then on from the start, unsaid, and lasts the whole battle.
   - **Your code**: `battle.start_weather(&"ash", holder)`, from an ability's `on_switch_event()` for example. It works for the engine's weathers too, and follows the rules of a move: false if that weather is on already; a primal weather refuses it, saying so; the Pokémon given, which may be left out, lengthens the engine's with its rock.

The engine keeps the count: it lasts `weather_turns` of the `battle` config (5), the turn it starts counted; its effect does nothing on the last. No rock lengthens yours. One weather is on at a time; while Air Lock or Cloud Nine is on the field, your effect is not asked, and the turns go on.

**Its words**, in your translations: `wg.battle.ash` as it starts, `wg.battle.ash.ended` as it ends. Its animation: an `ash` row in `weathers` of the animations' table ([Animate moves in battle](Animate-moves-in-battle)).

What reads any weather reads yours: Moonlight heals less, Weather Ball is stronger (it stays Normal).

**Replacing one of the engine's.** Registered under `rain`, your script takes the place of all that the engine's rain does itself: Water moves strengthened and Fire moves weakened; under `sandstorm`, its damage and the Rock types' defense. Its words as it starts and ends, its turns and its rock stay, and so does what reads the weather by its name: Swift Swim, Thunder, Hydration, Solar Beam…

## The hooks

Asked of every effect concerned, in this order: the battlers' own effects (confusion…), their statuses, their sides' effects (walls, Mist), the weather, the terrain, the field's effects, the battlers' abilities, their allies' abilities that reach allies, then their held items; battlers fastest first.

An ability that acts for its holder's allies too (an aura, Sweet Veil) overrides `reaches_allies()` to return true: it is then asked with each ally's effects on the field, so its hooks must look at whom they are asked about (`target.side == holder.side`), not take `holder` for granted.

| Hook | When | Returns |
|---|---|---|
| `on_switch_event(battle, who, with)` | `with` comes onto the field in place of `who` (the same at the start) | |
| `on_weather_change(battle, felt, last)` | the weather felt changed: started, ended, cleared, Air Lock coming or going (extremely harsh sunlight felt as `sunny`, heavy rain as `rain`) | |
| `on_terrain_change(battle, terrain, last)` | a terrain started, replaced another or ended (empty: none) (the terrain seeds) | |
| `on_two_turn_shortcut(battle, user, move)` | the user's two-turn move has charged (Power Herb) | true makes it hit this turn |
| `on_pre_ability_change(battle, ability, target)` | the target's ability is about to change (Trace); asked of its effects (a primal weather ending) | |
| `on_post_action_event(battle)` | after each action, and each entry on the field | |
| `leaves_after_action(battle)` | U-turn landed: will its target leave once the action is over (Emergency Exit)? | true: U-turn's user stays |
| `on_end_turn_event(battle)` | at the end of each turn | |
| `on_delete(battle)` | once the effect has ended, or once taken away (Rapid Spin, Defog, Tidy Up) | |
| `rapid_spin_affected()` | Rapid Spin, Defog or Tidy Up lands: does it take this away (a bind, Leech Seed, a hazard)? | true |
| `on_side_swap(to)` | Court Change took this side's effect to the other side (`to`) | |
| `on_baton_pass(battle, to)` | its holder leaves by Baton Pass: the effect `to`, coming in, takes (Leech Seed, a doll, Embargo…) | an effect, or null: not passed |
| `on_held_item_use_prevention()` | an item is read (`active_item(battle)`): does this stop it working, its holder's (Embargo) or every battler's from the field (Magic Room)? | true |
| `forced_choice(battle)` | the holder's action, chosen by no one (a recharge) | a `WgBattleChoice`, or null |
| `on_move_disabled_check(battle, user, move)` | the move is offered (Choice items, Disable) | events saying why not; `[]`: allowed |
| `on_speed_bypass_check(battle, user, move)` | the turn's order is drawn (Quick Claw) | events said if it goes first; `[]`: no |
| `move_priority(user, move, priority)` | the move's priority (Gale Wings) | the priority |
| `on_move_prevention_user(battle, user, targets, move)` | the user tries to move (asleep, flinched) | `WgBattleEffect.PREVENT` stops it |
| `on_move_prevention_foe(battle, user, targets, move)` | a foe of its holder tries to move, asked after the user's own effects (Imprison) | `WgBattleEffect.PREVENT` stops it |
| `on_move_reflection(battle, user, target, move)` | a `reflectable` status move reached `target`, accuracy, immunity and Protect tested (Magic Coat) | true sends it back, played by `target` on `user` |
| `on_move_type_change(battle, user, targets, move, type)` | after "used" (Liquid Voice) | the type |
| `on_pre_accuracy_check(battle, user, targets, move)` | before immunities and accuracy, once the move is found usable (Protean) | |
| `on_move_ability_immunity(battle, user, target, move)` | the target's ability keeps the move off (Levitate) | true |
| `on_move_prevention_target(battle, user, target, move)` | the move is to reach the target (Protect, extremely harsh sunlight on a Water move) | true keeps it off |
| `on_post_accuracy_check(battle, user, targets, move)` | the move reached its targets, before its damage (strong winds' words) | |
| `chance_of_hit_multiplier(user, target, move)` | the accuracy (Compound Eyes, Sand Veil) | a factor |
| `prevents_critical_hit(user, target, move)` | before the critical draw (Shell Armor) | true |
| `critical_count_modifier(user, target, move)` | the critical stage (Focus Energy) | stages added |
| `base_power_multiplier(user, target, move, power)` | the move's power (Iron Fist) | a factor |
| `attack_multiplier(user, target, move, stat)` | the attacking stat (Water Bubble) | a factor |
| `defense_multiplier(user, target, move, stat)` | the defending stat (Marvel Scale) | a factor |
| `mod1_multiplier(user, target, move, critical)` | damage, first modifier (a burn, a wall, the weather) | a factor |
| `mod2_multiplier(user, target, move)` | damage, after the critical hit (Life Orb) | a factor |
| `mod3_multiplier(user, target, move, effectiveness)` | damage, after the types (Tinted Lens) | a factor |
| `type_factor(type, defending)` | a type on the holder's type (Foresight) | the factor; `-1`: unchanged |
| `damage_from_move(battle, target, amount, user, move, said)` | the blow is dealt (Focus Sash, Sturdy) | the damage |
| `blow_prevention(battle, target, amount, user, move)` | the blow is about to be dealt (Disguise) | `true` keeps it off: no HP, no words, nothing after it |
| `on_post_damage(battle, target, lost, launcher, move)` | after a blow, target standing (Rocky Helmet) | |
| `on_post_damage_death(battle, target, lost, launcher, move)` | after a blow that made it faint (Moxie) | |
| `on_battler_fainted(battle, fainted)` | a Pokémon is fainting, its effects still on it; asked of the other abilities on the field, its allies' then its foes' (Receiver, Soul-Heart), then of every battler's own effects on the field (Sky Drop), then, after its fainting words, of its ability (a primal weather ending) | |
| `on_post_hurt(battle, target, lost)` | after damage that is no move's blow (the weather, a status, recoil, Spikes), target standing (Emergency Exit) | |
| `on_post_substitute_damage(battle, target, taken, launcher, move)` | the launcher's effects only, after its blow a doll took (Life Orb); nothing else after a blow is asked | |
| `on_pre_drain(battle, user, target, move)` | a drain (Big Root) | a factor |
| `effect_chance_modifier(move)` | the added effect's chance | a factor |
| `stat_modifier(stat)` | the holder's stat (paralysis, Guts) | a factor |
| `on_status_prevention(battle, target, status, launcher, move)` | a status is to be given | `PREVENT` keeps it out |
| `on_post_status_change(battle, status, target, launcher, move)` | a status was given (Synchronize); asked of the target's effects, then of its launcher's ability (Poison Puppeteer) | |
| `on_stat_change(battle, target, stat, stages, launcher, move)` | a stage is to change (Contrary) | the stages |
| `on_stat_change_prevention(battle, target, stat, stages, launcher, move)` | a stage is to change, up or down (a doll) | `PREVENT` keeps it, unsaid |
| `on_stat_decrease_prevention(battle, target, stat, stages, launcher, move)` | a stage is to fall (Clear Body, Mist) | `PREVENT` keeps it |
| `on_stat_reflection(battle, target, stat, launcher, move)` | another is to lower a stage, nothing keeping it (Mirror Armor) | true: the launcher's falls in its place |
| `on_stat_change_post(battle, target, stat, stages, launcher, move)` | a stage changed (Defiant) | |
| `on_foe_stat_rise(battle, foe, stat, stages)` | a foe's stage rose, not by copying another's (Mirror Herb, Opportunist) | |
| `on_foe_focus(battle, foe, focus)` | a foe took Focus Energy or Dragon Cheer by a move (Opportunist) | |
| `on_move_missed(battle, user, target, move)` | the holder's move missed on its accuracy (Blunder Policy) | |
| `on_post_item_change(battle, target, item, launcher, move)` | a held item changed hands (Unburden) | |
| `on_berry_eaten(battle, eater, berry)` | the battler ate a berry, after its effect (Cheek Pouch) | |
| `on_flung(battle)` | an item's only: a new effect of the item for the target Fling threw it at (White Herb, Mental Herb) | nothing |
| `harvested(battle)` | an item's only: its holder got it back by Harvest (a healing berry low enough, Persim confused, Leppa out of PP) | nothing |
| `eaten_by_force(battle)` | an item's only: a new effect of the berry for its eater, eaten through Pluck or Bug Bite (the healing berries) | true if it acted, else the item's use acts |
| `on_drain_prevention(battle, user, target, amount)` | `user` is to get back HP drained from `target`, full or not (Liquid Ooze) | `PREVENT` keeps the heal off |
| `escape_refusal(battle, battler, running)` | the battler tries to run or switch (Arena Trap, Wrap) | true keeps it in |
| `on_flee_passthrough(battle, battler)` | the battler tries to run (Run Away) | true lets it |

Other members of `WgBattleEffect`: `counter` (turns left, one less each end of turn; `-1`: no end), `count_down()`, `kill()`, `is_dead()`. A procedure gives a battler an effect of your own with `battler.add_effect(effect)`; the battle finds it again with `battler.effect(name)`.

## The engine's abilities

`intimidate`, `defeatist`, `rivalry`, `slow_start`, `wonder_skin`, `merciless`, `drizzle`, `drought`, `sand_stream`, `snow_warning`, `air_lock`, `cloud_nine`, `mold_breaker`, `teravolt`, `turboblaze`, `anticipation`, `download`, `forewarn`, `pressure`, `frisk`, `regenerator`, `shed_skin`, `hydration`, `rain_dish`, `ice_body`, `speed_boost`, `solar_power`, `blaze`, `overgrow`, `torrent`, `swarm`, `steelworker`, `iron_fist`, `sand_force`, `thick_fat`, `swift_swim`, `chlorophyll`, `sand_rush`, `slush_rush`, `electric_surge`, `grassy_surge`, `misty_surge`, `psychic_surge`, `surge_surfer`, `quick_feet`, `guts`, `marvel_scale`, `water_absorb`, `volt_absorb`, `sap_sipper`, `storm_drain`, `clear_body`, `shield_dust`, `inner_focus`, `own_tempo`, `leaf_guard`, `sweet_veil`, `hustle`, `sand_veil`, `snow_cloak`, `keen_eye`, `hyper_cutter`, `shell_armor`, `battle_armor`, `gale_wings`, `run_away`, `levitate`, `sturdy`, `oblivious`, `aroma_veil`, `water_veil`, `dry_skin`, `effect_spore`, `poison_point`, `static`, `flame_body`, `poison_touch`, `cursed_body`, `rattled`, `weak_armor`, `stamina`, `steadfast`, `moxie`, `chilling_neigh`, `grim_neigh`, `schooling`, `immunity`, `insomnia`, `vital_spirit`, `huge_power`, `pure_power`, `fur_coat`, `flare_boost`, `toxic_boost`, `grass_pelt`, `tough_claws`, `stakeout`, `heatproof`, `multiscale`, `shadow_shield`, `reckless`, `fluffy`, `technician`, `compound_eyes`, `tangled_feet`, `serene_grace`, `super_luck`, `simple`, `wonder_guard`, `prankster`, `bulletproof`, `soundproof`, `moody`, `gooey`, `water_compaction`, `anger_point`, `synchronize`, `strong_jaw`, `tinted_lens`, `mega_launcher`, `neuroforce`, `filter`, `solid_rock`, `prism_armor`, `water_bubble`, `sheer_force`, `flash_fire`, `contrary`, `defiant`, `arena_trap`, `pickpocket`, `magician`, `unburden`, `trace`, `liquid_voice`, `aerilate`, `galvanize`, `pixilate`, `refrigerate`, `normalize`, `protean`, `battle_bond`, `harvest`, `symbiosis`, `disguise`, `stance_change`, `telepathy`, `plus`, `minus`, `cheek_pouch`, `liquid_ooze`, `rough_skin`, `iron_barbs`, `emergency_exit`, `wimp_out`, `unnerve`, `as_one`, `comatose`, `desolate_land`, `primordial_sea`, `delta_stream`, `dark_aura`, `fairy_aura`, `aura_break`, `victory_star`, `battery`, `friend_guard`, `flower_veil`, `queenly_majesty`, `dazzling`, `shadow_tag`, `limber`, `magma_armor`, `poison_heal`, `natural_cure`, `healer`, `bad_dreams`, `aftermath`, `innards_out`, `beast_boost`, `soul_heart`, `berserk`, `justified`, `color_change`, `stench`, `mummy`, `zen_mode`, `shields_down`, `power_construct`, `forecast`, `flower_gift`, `white_smoke`, `full_metal_body`, `big_pecks`, `competitive`, `tangling_hair`, `cute_charm`, `magnet_pull`, `motor_drive`, `lightning_rod`, `power_of_alchemy`, `receiver`, `dragon_s_maw`, `rocky_payload`, `transistor`, `sharpness`, `punk_rock`, `ice_scales`, `power_spot`, `steely_spirit`, `earth_eater`, `well_baked_body`, `libero`, `mind_s_eye`, `lingering_aroma`, `gorilla_tactics`, `armor_tail`, `tablets_of_ruin`, `sword_of_ruin`, `vessel_of_ruin`, `beads_of_ruin`, `intrepid_sword`, `dauntless_shield`, `supersweet_syrup`, `hospitality`, `curious_medicine`, `costar`, `screen_cleaner`, `supreme_overlord`, `pastel_veil`, `orichalcum_pulse`, `hadron_engine`, `anger_shell`, `cotton_down`, `electromorphosis`, `wind_power`, `wind_rider`, `steam_engine`, `seed_sower`, `sand_spit`, `thermal_exchange`, `toxic_chain`, `toxic_debris`, `wandering_spirit`, `perish_body`, `mirror_armor`, `poison_puppeteer`, `ball_fetch`, `cud_chew`, `good_as_gold`, `purifying_salt`, `mimicry`, `hunger_switch`, `ice_face`, `gulp_missile`, `zero_to_hero`, `neutralizing_gas`, `protosynthesis`, `quark_drive`, `commander`, `opportunist`.

## The engine's held items

`leftovers`, `life_orb`, `choice_band`, `choice_specs`, `choice_scarf`, `assault_vest`, `wide_lens`, `zoom_lens`, `lax_incense`, `bright_powder`, `sea_incense`, `sharp_beak`, `odd_incense`, `rock_incense`, `wave_incense`, `rose_incense`, `silk_scarf`, `charcoal`, `mystic_water`, `magnet`, `miracle_seed`, `never_melt_ice`, `black_belt`, `poison_barb`, `soft_sand`, `twisted_spoon`, `silver_powder`, `hard_stone`, `spell_tag`, `dragon_fang`, `black_glasses`, `metal_coat`, `flame_plate`, `splash_plate`, `zap_plate`, `meadow_plate`, `icicle_plate`, `fist_plate`, `toxic_plate`, `earth_plate`, `sky_plate`, `mind_plate`, `insect_plate`, `stone_plate`, `spooky_plate`, `draco_plate`, `iron_plate`, `dread_plate`, `pixie_plate`, `muscle_band`, `wise_glasses`, `adamant_orb`, `lustrous_orb`, `griseous_orb`, `soul_dew`, `electric_gem`, `fire_gem`, `water_gem`, `grass_gem`, `ice_gem`, `fighting_gem`, `poison_gem`, `ground_gem`, `flying_gem`, `psychic_gem`, `bug_gem`, `rock_gem`, `ghost_gem`, `dragon_gem`, `dark_gem`, `steel_gem`, `fairy_gem`, `normal_gem`, `expert_belt`, `metronome`, `occa_berry`, `passho_berry`, `wacan_berry`, `rindo_berry`, `yache_berry`, `chople_berry`, `kebia_berry`, `shuca_berry`, `coba_berry`, `payapa_berry`, `tanga_berry`, `charti_berry`, `kasib_berry`, `haban_berry`, `colbur_berry`, `babiri_berry`, `roseli_berry`, `chilan_berry`, `focus_sash`, `focus_band`, `rocky_helmet`, `air_balloon`, `weakness_policy`, `luminous_moss`, `snowball`, `absorb_bulb`, `cell_battery`, `shell_bell`, `flame_orb`, `toxic_orb`, `sticky_barb`, `king_s_rock`, `razor_fang`, `smoke_ball`, `ring_target`, `quick_claw`, `light_ball`, `thick_club`, `deep_sea_tooth`, `deep_sea_scale`, `metal_powder`, `quick_powder`, `eviolite`, `power_band`, `power_belt`, `power_bracer`, `power_lens`, `power_weight`, `macho_brace`, `iron_ball`, `razor_claw`, `scope_lens`, `leek`, `lucky_punch`, `big_root`, `white_herb`, `mental_herb`, `power_herb`, `electric_seed`, `grassy_seed`, `misty_seed`, `psychic_seed`, `persim_berry`, `cheri_berry`, `chesto_berry`, `pecha_berry`, `rawst_berry`, `aspear_berry`, `lum_berry`, `leppa_berry`, `liechi_berry`, `ganlon_berry`, `salac_berry`, `petaya_berry`, `apicot_berry`, `starf_berry`, `lansat_berry`, `micle_berry`, `custap_berry`, `jaboca_berry`, `rowap_berry`, `kee_berry`, `maranga_berry`, `black_sludge`, `red_card`, `eject_button`, `oran_berry`, `sitrus_berry`, `berry_juice`, `figy_berry`, `wiki_berry`, `mago_berry`, `aguav_berry`, `iapapa_berry`, `enigma_berry`, `fairy_feather`, `adamant_crystal`, `lustrous_globe`, `griseous_core`, `wellspring_mask`, `hearthflame_mask`, `cornerstone_mask`, `punching_glove`, `covert_cloak`, `clear_amulet`, `room_service`, `eject_pack`, `throat_spray`, `mirror_herb`, `blunder_policy`, `berserk_gene`, `adrenaline_orb`.

Protective Pads have no effect of their own: `makes_contact()` of `battle_field.gd` reads them, as Long Reach, and Punching Glove for the moves flagged `punch`. Throat Spray acts after the moves flagged `sound`. Covert Cloak stops any status or stat drop a damaging move gives through `give_status()` or `change_stage()`; a move of yours whose added effect is something else asks `keeps_off()` of `items/covert_cloak.gd` before it acts. Ability Shield, Utility Umbrella and Loaded Dice have no effect of their own either: `breaks_the_mold()` and `can_change()` of `battle_abilities.gd` read the shield (give the first the Pokémon whose ability is asked), `weather_felt()` of `battle_field.gd` the umbrella (give it the Pokémon that feels the weather), the multi-hit moves the dice. Float Stone has none either: Low Kick, Heavy Slam and Sky Drop read a weight by `weight_of()` of `battle_items.gd`, which halves it; a move of yours that reads a weight calls it too, not the battler's `weight()`. Lagging Tail and Full Incense have none either: `battle_order.gd` moves their holder last in its priority (`lags_behind()`), as Stall. Red Orb and Blue Orb have none either: `battle_forms.gd` gives Groudon and Kyogre their Primal Reversion as they come in, before any ability (`PRIMAL_ORBS`). King's Rock and Razor Fang act on the moves flagged `flinch_item`. A plate strengthens the type the battle config's `plate_types` gives it, the one Judgment takes; a gem, the type its id starts with (`fire_gem`: Fire). A berry curing a status cures what its item's `statuses` lists (see [Make an item work in battle](Make-an-item-work-in-battle)), as soon as its holder is given one of them; Lum Berry given a status by no move (Toxic Spikes) is eaten for nothing, as the reference's. The pinch berries (Liechi to Starf, Lansat, Micle, Custap) act once their holder is at a quarter of its HP (a half with Gluttony); Jaboca and Rowap Berry hurt the user of a physical or special blow, Kee and Maranga Berry raise a defense; Occa to Roseli Berry halve a super effective blow of their type, Chilan Berry any Normal blow; these have no use of their item's, so their `kind` may be anything. A foe with Unnerve or As One keeps every berry uneaten; a berry of your own does the same by extending `res://addons/wildgrass/battle/items/berry.gd` and asking `is_unnerved(battle)`.

Replacing one of these ids with your own script replaces the engine's effect.

## Check it

Play a battle made in code and look for the `ability` and `item` events (the banners) and your words (see [Drive a battle in code](Drive-a-battle-in-code)). `Wildgrass.battles.effect_script(&"ability", &"filter")` returns the script registered, or null; for a `&"status"` or a `&"weather"`, only your game's own.

## See also

- [Add an ability](Add-an-ability): the ability's resource.
- [Add an item](Add-an-item): the item's resource.
- [Write a move effect](Write-a-move-effect): what a move does.
- [Make an item work in battle](Make-an-item-work-in-battle): items used from the bag.
