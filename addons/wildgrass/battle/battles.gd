# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## Battles (feature 33): makes them, knows the moves' procedures, and plays
## a wild one on the battle screen. `Wildgrass.battles`.
class_name WgBattlesService
extends RefCounted

## A battle was played to its end, with `result` (`won`, `lost`, `fled`,
## `caught`, `blown_away`, `foe_fled`), before the player is sent back.
signal ended(result: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _BattleCap := preload("res://addons/wildgrass/battle/battle_cap.gd")
const _Basic := preload("res://addons/wildgrass/battle/procedures/basic.gd")
const _Roar := preload("res://addons/wildgrass/battle/procedures/roar.gd")
const _LockOnMove := preload("res://addons/wildgrass/battle/procedures/lock_on.gd")
const _Failing := preload("res://addons/wildgrass/battle/procedures/failing.gd")
const _Feint := preload("res://addons/wildgrass/battle/procedures/feint.gd")
const _Rollout := preload("res://addons/wildgrass/battle/procedures/rollout.gd")
const _Counter := preload("res://addons/wildgrass/battle/procedures/counter.gd")
const _TwoTurns := preload("res://addons/wildgrass/battle/procedures/two_turns.gd")
const _Outrage := preload("res://addons/wildgrass/battle/procedures/outrage.gd")
const _TypeByItem := preload("res://addons/wildgrass/battle/procedures/type_by_item.gd")
const _Revenge := preload("res://addons/wildgrass/battle/procedures/revenge.gd")
const _Thunder := preload("res://addons/wildgrass/battle/procedures/thunder.gd")
const _StatusStat := preload("res://addons/wildgrass/battle/move_procedure.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const _OwnEffects := preload("res://addons/wildgrass/battle/own_effects.gd")
const _Trainers := preload("res://addons/wildgrass/battle/trainers.gd")
const _AiWeighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _BattleScenery := preload("res://addons/wildgrass/battle/battle_scenery.gd")
const _BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")

const PROCEDURES: Dictionary[StringName, GDScript] = {
	&"basic": _Basic,
	&"stat": _StatusStat,
	&"status": _StatusStat,
	&"self_stat": preload("res://addons/wildgrass/battle/procedures/self_stat.gd"),
	&"self_status": preload("res://addons/wildgrass/battle/procedures/self_status.gd"),
	&"struggle": preload("res://addons/wildgrass/battle/procedures/struggle.gd"),
	&"multi_hit": preload("res://addons/wildgrass/battle/procedures/multi_hit.gd"),
	&"2hits": preload("res://addons/wildgrass/battle/procedures/two_hits.gd"),
	&"recoil": preload("res://addons/wildgrass/battle/procedures/recoil.gd"),
	&"absorb": preload("res://addons/wildgrass/battle/procedures/absorb.gd"),
	&"dream_eater": preload("res://addons/wildgrass/battle/procedures/dream_eater.gd"),
	&"stomp": preload("res://addons/wildgrass/battle/procedures/stomp.gd"),
	&"facade": preload("res://addons/wildgrass/battle/procedures/facade.gd"),
	&"brine": preload("res://addons/wildgrass/battle/procedures/brine.gd"),
	&"venoshock": preload("res://addons/wildgrass/battle/procedures/venoshock.gd"),
	&"hex": preload("res://addons/wildgrass/battle/procedures/hex.gd"),
	&"smelling_salt": preload("res://addons/wildgrass/battle/procedures/smelling_salt.gd"),
	&"wakeup_slap": preload("res://addons/wildgrass/battle/procedures/wakeup_slap.gd"),
	&"electro_ball": preload("res://addons/wildgrass/battle/procedures/electro_ball.gd"),
	&"gyro_ball": preload("res://addons/wildgrass/battle/procedures/gyro_ball.gd"),
	&"return": preload("res://addons/wildgrass/battle/procedures/return.gd"),
	&"frustration": preload("res://addons/wildgrass/battle/procedures/frustration.gd"),
	&"acrobatics": preload("res://addons/wildgrass/battle/procedures/acrobatics.gd"),
	&"assurance": preload("res://addons/wildgrass/battle/procedures/assurance.gd"),
	&"revenge": _Revenge,
	&"avalanche": _Revenge,
	&"payback": preload("res://addons/wildgrass/battle/procedures/payback.gd"),
	&"retaliate": preload("res://addons/wildgrass/battle/procedures/retaliate.gd"),
	&"stomping_tantrum": preload("res://addons/wildgrass/battle/procedures/stomping_tantrum.gd"),
	&"last_resort": preload("res://addons/wildgrass/battle/procedures/last_resort.gd"),
	&"fusion_flare": preload("res://addons/wildgrass/battle/procedures/fusion_flare.gd"),
	&"fusion_bolt": preload("res://addons/wildgrass/battle/procedures/fusion_bolt.gd"),
	&"fury_cutter": preload("res://addons/wildgrass/battle/procedures/fury_cutter.gd"),
	&"echo": preload("res://addons/wildgrass/battle/procedures/echo.gd"),
	&"rage": preload("res://addons/wildgrass/battle/procedures/rage.gd"),
	&"psywave": preload("res://addons/wildgrass/battle/procedures/psywave.gd"),
	&"endeavor": preload("res://addons/wildgrass/battle/procedures/endeavor.gd"),
	&"final_gambit": preload("res://addons/wildgrass/battle/procedures/final_gambit.gd"),
	&"trump_card": preload("res://addons/wildgrass/battle/procedures/trump_card.gd"),
	&"magnitude": preload("res://addons/wildgrass/battle/procedures/magnitude.gd"),
	&"triple_kick": preload("res://addons/wildgrass/battle/procedures/triple_kick.gd"),
	&"present": preload("res://addons/wildgrass/battle/procedures/present.gd"),
	&"judgment": _TypeByItem,
	&"multi_attack": _TypeByItem,
	&"revelation_dance": preload("res://addons/wildgrass/battle/procedures/revelation_dance.gd"),
	&"natural_gift": preload("res://addons/wildgrass/battle/procedures/natural_gift.gd"),
	&"techno_blast": preload("res://addons/wildgrass/battle/procedures/techno_blast.gd"),
	&"snore": preload("res://addons/wildgrass/battle/procedures/snore.gd"),
	&"sucker_punch": preload("res://addons/wildgrass/battle/procedures/sucker_punch.gd"),
	&"synchronoise": preload("res://addons/wildgrass/battle/procedures/synchronoise.gd"),
	&"fake_out": _Basic,
	&"burn_up": preload("res://addons/wildgrass/battle/procedures/burn_up.gd"),
	&"feint": _Feint,
	&"hyperspace_hole": _Feint,
	&"throat_chop": preload("res://addons/wildgrass/battle/procedures/throat_chop.gd"),
	&"core_enforcer": preload("res://addons/wildgrass/battle/procedures/core_enforcer.gd"),
	&"spectral_thief": preload("res://addons/wildgrass/battle/procedures/spectral_thief.gd"),
	&"knock_off": preload("res://addons/wildgrass/battle/procedures/knock_off.gd"),
	&"incinerate": preload("res://addons/wildgrass/battle/procedures/incinerate.gd"),
	&"pollen_puff": preload("res://addons/wildgrass/battle/procedures/pollen_puff.gd"),
	&"sparkling_aria": preload("res://addons/wildgrass/battle/procedures/sparkling_aria.gd"),
	&"plasma_fists": preload("res://addons/wildgrass/battle/procedures/plasma_fists.gd"),
	&"secret_power": preload("res://addons/wildgrass/battle/procedures/secret_power.gd"),
	&"fling": preload("res://addons/wildgrass/battle/procedures/fling.gd"),
	&"bestow": preload("res://addons/wildgrass/battle/procedures/bestow.gd"),
	&"recycle": preload("res://addons/wildgrass/battle/procedures/recycle.gd"),
	&"belch": preload("res://addons/wildgrass/battle/procedures/belch.gd"),
	&"rollout": _Rollout,
	&"ice_ball": _Rollout,
	&"uproar": preload("res://addons/wildgrass/battle/procedures/uproar.gd"),
	&"bide": preload("res://addons/wildgrass/battle/procedures/bide.gd"),
	&"pursuit": preload("res://addons/wildgrass/battle/procedures/pursuit.gd"),
	&"round": preload("res://addons/wildgrass/battle/procedures/round.gd"),
	&"after_you": preload("res://addons/wildgrass/battle/procedures/after_you.gd"),
	&"quash": preload("res://addons/wildgrass/battle/procedures/quash.gd"),
	&"instruct": preload("res://addons/wildgrass/battle/procedures/instruct.gd"),
	&"destiny_bond": preload("res://addons/wildgrass/battle/procedures/destiny_bond.gd"),
	&"focus_punch": preload("res://addons/wildgrass/battle/procedures/prepared.gd"),
	&"beak_blast": preload("res://addons/wildgrass/battle/procedures/beak_blast.gd"),
	&"shell_trap": preload("res://addons/wildgrass/battle/procedures/shell_trap.gd"),
	&"counter": _Counter,
	&"mirror_coat": _Counter,
	&"metal_burst": _Counter,
	&"foul_play": preload("res://addons/wildgrass/battle/procedures/foul_play.gd"),
	&"photon_geyser": preload("res://addons/wildgrass/battle/procedures/photon_geyser.gd"),
	&"flying_press": preload("res://addons/wildgrass/battle/procedures/flying_press.gd"),
	&"fell_stinger": preload("res://addons/wildgrass/battle/procedures/fell_stinger.gd"),
	&"flame_burst": preload("res://addons/wildgrass/battle/procedures/flame_burst.gd"),
	&"relic_song": preload("res://addons/wildgrass/battle/procedures/relic_song.gd"),
	&"tri_attack": _Basic,
	&"a_fang": preload("res://addons/wildgrass/battle/procedures/fang.gd"),
	&"full_crit": preload("res://addons/wildgrass/battle/procedures/full_crit.gd"),
	&"sacred_sword": preload("res://addons/wildgrass/battle/procedures/sacred_sword.gd"),
	&"psyshock": preload("res://addons/wildgrass/battle/procedures/psyshock.gd"),
	&"false_swipe": preload("res://addons/wildgrass/battle/procedures/false_swipe.gd"),
	&"fixed_damage": preload("res://addons/wildgrass/battle/procedures/fixed_damage.gd"),
	&"hp_eq_level": preload("res://addons/wildgrass/battle/procedures/hp_eq_level.gd"),
	&"super_fang": preload("res://addons/wildgrass/battle/procedures/super_fang.gd"),
	&"ohko": preload("res://addons/wildgrass/battle/procedures/ohko.gd"),
	&"flail": preload("res://addons/wildgrass/battle/procedures/flail.gd"),
	&"eruption": preload("res://addons/wildgrass/battle/procedures/eruption.gd"),
	&"wring_out": preload("res://addons/wildgrass/battle/procedures/wring_out.gd"),
	&"low_kick": preload("res://addons/wildgrass/battle/procedures/low_kick.gd"),
	&"heavy_slam": preload("res://addons/wildgrass/battle/procedures/heavy_slam.gd"),
	&"stored_power": preload("res://addons/wildgrass/battle/procedures/stored_power.gd"),
	&"jump_kick": preload("res://addons/wildgrass/battle/procedures/jump_kick.gd"),
	&"explosion": preload("res://addons/wildgrass/battle/procedures/explosion.gd"),
	&"2turns": _TwoTurns,
	&"solar_beam": preload("res://addons/wildgrass/battle/procedures/solar_beam.gd"),
	&"thunder": _Thunder,
	&"hurricane": _Thunder,
	&"weather_ball": preload("res://addons/wildgrass/battle/procedures/weather_ball.gd"),
	&"hidden_power": preload("res://addons/wildgrass/battle/procedures/hidden_power.gd"),
	&"growth": preload("res://addons/wildgrass/battle/procedures/growth.gd"),
	&"reload": preload("res://addons/wildgrass/battle/procedures/reload.gd"),
	&"outrage": _Outrage,
	&"thrash": _Outrage,
	&"future_sight": preload("res://addons/wildgrass/battle/procedures/future_sight.gd"),
	&"protect": preload("res://addons/wildgrass/battle/procedures/protect.gd"),
	&"bind": preload("res://addons/wildgrass/battle/procedures/bind.gd"),
	&"cantflee": preload("res://addons/wildgrass/battle/procedures/cant_flee.gd"),
	&"smack_down": preload("res://addons/wildgrass/battle/procedures/smack_down.gd"),
	&"foresight": preload("res://addons/wildgrass/battle/procedures/foresight.gd"),
	&"disable": preload("res://addons/wildgrass/battle/procedures/disable.gd"),
	&"heal_block": preload("res://addons/wildgrass/battle/procedures/heal_block.gd"),
	&"leech_seed": preload("res://addons/wildgrass/battle/procedures/leech_seed.gd"),
	&"payday": preload("res://addons/wildgrass/battle/procedures/payday.gd"),
	&"attract": preload("res://addons/wildgrass/battle/procedures/attract.gd"),
	&"taunt": preload("res://addons/wildgrass/battle/procedures/taunt.gd"),
	&"rest": preload("res://addons/wildgrass/battle/procedures/rest.gd"),
	&"yawn": preload("res://addons/wildgrass/battle/procedures/yawn.gd"),
	&"substitute": preload("res://addons/wildgrass/battle/procedures/substitute.gd"),
	&"helping_hand": preload("res://addons/wildgrass/battle/procedures/helping_hand.gd"),
	&"follow_me": preload("res://addons/wildgrass/battle/procedures/follow_me.gd"),
	&"ally_switch": preload("res://addons/wildgrass/battle/procedures/ally_switch.gd"),
	&"mirror_move": preload("res://addons/wildgrass/battle/procedures/mirror_move.gd"),
	&"heal": preload("res://addons/wildgrass/battle/procedures/heal.gd"),
	&"heal_bell": preload("res://addons/wildgrass/battle/procedures/heal_bell.gd"),
	&"haze": preload("res://addons/wildgrass/battle/procedures/haze.gd"),
	&"splash": preload("res://addons/wildgrass/battle/procedures/splash.gd"),
	&"add_type": preload("res://addons/wildgrass/battle/procedures/add_type.gd"),
	&"reflect": preload("res://addons/wildgrass/battle/procedures/reflect.gd"),
	&"safe_guard": preload("res://addons/wildgrass/battle/procedures/safe_guard.gd"),
	&"aqua_ring": preload("res://addons/wildgrass/battle/procedures/aqua_ring.gd"),
	&"perish_song": preload("res://addons/wildgrass/battle/procedures/perish_song.gd"),
	&"lock_on": _LockOnMove,
	&"mind_reader": _LockOnMove,
	&"laser_focus": preload("res://addons/wildgrass/battle/procedures/laser_focus.gd"),
	&"curse": preload("res://addons/wildgrass/battle/procedures/curse.gd"),
	&"magnet_rise": preload("res://addons/wildgrass/battle/procedures/magnet_rise.gd"),
	&"sky_drop": preload("res://addons/wildgrass/battle/procedures/sky_drop.gd"),
	&"transform": preload("res://addons/wildgrass/battle/procedures/transform.gd"),
	&"brick_break": preload("res://addons/wildgrass/battle/procedures/brick_break.gd"),
	&"thing_sport": preload("res://addons/wildgrass/battle/procedures/thing_sport.gd"),
	&"weather": preload("res://addons/wildgrass/battle/procedures/weather.gd"),
	&"heal_weather": preload("res://addons/wildgrass/battle/procedures/heal_weather.gd"),
	&"terrain": preload("res://addons/wildgrass/battle/procedures/terrain.gd"),
	&"pledge": preload("res://addons/wildgrass/battle/procedures/pledge.gd"),
	&"u_turn": preload("res://addons/wildgrass/battle/procedures/u_turn.gd"),
	&"roar": _Roar,
	&"dragon_tail": _Roar,
	&"thief": preload("res://addons/wildgrass/battle/procedures/thief.gd"),
	&"trick": preload("res://addons/wildgrass/battle/procedures/trick.gd"),
	&"pluck": preload("res://addons/wildgrass/battle/procedures/pluck.gd"),
	&"spike": preload("res://addons/wildgrass/battle/procedures/spikes.gd"),
	&"toxic_spike": preload("res://addons/wildgrass/battle/procedures/toxic_spikes.gd"),
	&"stealth_rock": preload("res://addons/wildgrass/battle/procedures/stealth_rock.gd"),
	&"sticky_web": preload("res://addons/wildgrass/battle/procedures/sticky_web.gd"),
	&"rapid_spin": preload("res://addons/wildgrass/battle/procedures/rapid_spin.gd"),
	&"defog": preload("res://addons/wildgrass/battle/procedures/defog.gd"),
	&"court_change": preload("res://addons/wildgrass/battle/procedures/court_change.gd"),
	&"tidy_up": preload("res://addons/wildgrass/battle/procedures/tidy_up.gd"),
	&"gastro_acid": preload("res://addons/wildgrass/battle/procedures/gastro_acid.gd"),
	&"embargo": preload("res://addons/wildgrass/battle/procedures/embargo.gd"),
	&"magic_room": preload("res://addons/wildgrass/battle/procedures/magic_room.gd"),
	&"baton_pass": preload("res://addons/wildgrass/battle/procedures/baton_pass.gd"),
	&"happy_hour": preload("res://addons/wildgrass/battle/procedures/happy_hour.gd"),
	&"psychic_noise": preload("res://addons/wildgrass/battle/procedures/psychic_noise.gd"),
}

@warning_ignore("shadowed_global_identifier") var log: _Log
## The trainers the player fights (step 7): `register`, `add_source`,
## `find`, `ids`.
var trainers: _Trainers
## True from a battle's start to its end, its transition and the evolutions
## after included (`play()`): the map stands still meanwhile, as the
## reference's, which leaves the map for the battle.
var playing := false

## What a battle on the screen needs, given by the engine: the party, the
## music, the screens, the Pokémon maker (`Wildgrass.pokemon`), the player
## (`Wildgrass.trainer`), the maps (their battle background, the return
## point), the story (its flags and values), the bag (the Exp. Share, the
## money), the Pokédex, the events (the defeat's common event), the
## encounters and the quests (a Pokémon caught or beaten), the abilities
## (their names in the words: Trace), the hooks (the player's picture).
var party: WgPartyService
var audio: WgAudioService
var screens: WgScreensService
var maker: WgPokemonService
var player: WgTrainerService
var maps: WgMapsService
var story: WgStoryService
var bag: WgBagService
var pokedex: WgPokedexService
var events: WgEventsService
var encounters: WgEncountersService
var quests: WgQuestsService
var abilities: WgAbilitiesService
var hooks: WgHooksService
## The weather shown on the map, which a battle starts with (step 6b).
var weather: WgWeatherService
## The Nuzlocke mode, its rules on each battle played; null: none.
var nuzlocke: WgNuzlockeService

## Whether the player is asked to switch when a trainer's Pokémon fainted
## (step 7c): the `battle_style` option sets it.
var offers_switch := true
## The background the battles show over the map's, as an event chose it
## (step 9, `WgEventBattleBackground`); a warp forgets it, unless the
## `battle` config's `background_kept_condition` holds. Not saved, as the
## reference's.
var background: Texture2D

var _config: _ConfigRegistry
var _types: _Types
var _moves: _Moves
var _scripts: Dictionary[StringName, GDScript] = {}
var _made: Dictionary[StringName, WgMoveProcedure] = {}
var _warned: Dictionary[StringName, bool] = {}
var _item_uses: Dictionary[StringName, Dictionary] = {}
var _catch_rules: Dictionary[StringName, Callable] = {}
## The AI's weighings by procedure: `[{level, weighing}]`, the highest
## level first (step 7b).
var _ai_weighings: Dictionary[StringName, Array] = {}
## The effects of abilities and held items, by kind (`ability`, `item`)
## then symbol.
var _effects: Dictionary[StringName, Dictionary] = {&"ability": {}, &"item": {}}
## Draws each battle's seed.
var _rng := RandomNumberGenerator.new()
## Where the player's picture is read from.
var _paths: _Paths


func _init(
	logger: _Log, config: _ConfigRegistry, types: _Types, moves: _Moves, paths: _Paths
) -> void:
	log = logger
	trainers = _Trainers.new(paths, logger)
	_paths = paths
	_config = config
	_types = types
	_moves = moves
	for name: StringName in PROCEDURES:
		_scripts[name] = PROCEDURES[name]
	_Items.register(self)
	_Catch.register(self)
	_OwnEffects.register(self)
	_AiWeighing.register(self)
	preload("res://addons/wildgrass/battle/more_procedures.gd").register(self)


func config() -> WgBattleConfig:
	return _config.get_config(&"battle") as WgBattleConfig


## A new battle of `setup`.
func create(setup: WgBattleSetup) -> WgBattle:
	return WgBattle.new(setup, config(), _types, _moves, self, log)


## Makes `use` the battle use of the items of `kind` (step 4): `refusal`,
## `func(battle, battler, item) -> String`, a key or "" if it can be used on
## that battler; `use`, `func(battle, battler, item, move: int) -> bool`,
## true if it did something; `move` true if it asks a move first (PP);
## `active` true if it works on the Pokémon on the field, none asked (an X
## item). A game's wins over the engine's.
func add_item_use(kind: StringName, use: Dictionary) -> void:
	_item_uses[kind] = use


## The battle use of `kind`; {} if it has none.
func item_use_of(kind: StringName) -> Dictionary:
	return _item_uses.get(kind, {})


## Makes `rule` the balls' catch rule `name` (step 4): `func(battle, target,
## ball, rate: float) -> float`, the species' rate through the ball.
func add_catch_rule(name: StringName, rule: Callable) -> void:
	_catch_rules[name] = rule


func catch_rules() -> Dictionary[StringName, Callable]:
	return _catch_rules


## A caught Pokémon has somewhere to go: the party, else a box.
func has_room() -> bool:
	return party == null or party.can_receive()


## Seeds the battles' seeds: the same battles again.
func seed(value: int) -> void:
	_rng.seed = value


## A wild battle against `found`, an encounter's Pokémon (`{species, form,
## level, shiny_rate, gender, nature, held_item}`, `shiny` forcing it;
## `pokemon`, a Pokémon ready, fought instead, as a script's: it keeps
## what the battle did to it (HP, status, PP), as the reference's;
## `can_flee`, true, and `can_lose`, false, from the event that starts it;
## `foe_flees`, false, a foe running away as soon as it may); a double
## against it and the first of its `others` (step 8), a triple against it
## and the first two; a horde, its first three on the field and the others
## each coming as one falls; the trainers `wild_allies()` names beside the
## player in it, as many as the foes leave places for; played
## on the battle
## screen; its result (`won`, `lost`, `fled`, `foe_fled`…), or &"" if it
## could not be played. The engine's `Wildgrass.encounters.start`.
## The `battle` config's `no_escape_flag` keeps the player from running
## away; the battle clears it.
func start_wild(found: Dictionary) -> StringName:
	var made := _wild_pokemon(found)
	if made == null or party == null:
		log.warn(
			&"battle",
			"no wild battle against %s: no Pokémon made or no party" % found.get("species", "?")
		)
		return &""
	var foes: Array[WgPokemon] = [made]
	var others: Array = found.get("others", [])
	for each: Variant in others:
		var other := _wild_pokemon(each) if each is Dictionary else null
		if other != null:
			foes.append(other)
	var setup := WgBattleSetup.wild(party.all(), foes)
	setup.double = foes.size() > 1
	setup.triple = foes.size() > 2
	for ally: StringName in wild_allies():
		# Beside the player, as many as the foes leave places for.
		if ally.is_empty() or setup.allies.size() >= foes.size() - 1:
			continue
		if not _add_ally(setup, ally):
			log.warn(&"battle", "no ally in the wild: %s unknown or with no Pokémon" % ally)
	var flag := StringName(config().no_escape_flag)
	setup.can_flee = (
		bool(found.get("can_flee", true))
		and not (story != null and not flag.is_empty() and story.has(flag))
	)
	setup.can_lose = bool(found.get("can_lose", false))
	setup.foe_flees = bool(found.get("foe_flees", false))
	experience_rules(setup)
	catch_rules_of(setup, found)
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	var result := await play(battle)
	if story != null and not flag.is_empty():
		story.clear_flag(flag)
	var ready: Array = [found.get("pokemon")]
	for each: Variant in others:
		if each is Dictionary:
			ready.append((each as Dictionary).get("pokemon"))
	for battler: WgBattler in battle.sides[1]:
		if battler.pokemon in ready:
			battler.write_back()
	return result


## A battle against the trainer `id` (step 7, `trainers`), its Pokémon
## made fresh, played on the battle screen; its result (`won`, `lost`), or
## &"" if it could not be played: an unknown trainer, one with no Pokémon,
## a party with none able to fight. A trainer whose `double` is on fights
## two at a time (step 8), one whose `triple` is on three at a time, one
## whose `rotation` is on in rotation (feature 46).
## `options`: `with` (none), a second trainer's id, the two fighting
## together, two at a time, each its own in its place (step 8); `third`
## (none), a third trainer's, the three together, three at a time; `ally`
## (none), a trainer's id fighting beside the player, two at a time, its
## Pokémon in the second place (step 8), or against a trainer of three, in
## the middle, the player's at the ends; `second_ally` (none), a second
## one beside them, three at a time, the player's, the ally's and its own
## Pokémon dealt in turn to the three places; `team` (the
## party's), the Pokémon fighting for the player, as a team the party
## screen chose; `can_lose` (false), losing then not sending the player back;
## `ally_can_win` (false), the ally fighting on alone once the player's
## own are down (`WgBattleSetup.ally_can_win`);
## `music` (none), its battle's music (`play`); `max_level` (0, none), the
## level cap (step 11): every Pokémon above it fights at it, the party's
## as copies, and no experience is gained. No running away, no ball;
## the money won (`battle.prize`) goes to the bag. `id`, `with`, `third`,
## `ally` and `second_ally` may each be a trainer described by hand (`WgTrainer`), in no
## `trainers` folder (step 11); `battle_script` (none), the battle's own
## script (`WgBattleScript`, step 11), else a new one of the last of its
## trainers (the foes', then the allies') that has one (`battle_script`),
## as the reference's; `rotation` (false), this battle fought in rotation
## (feature 46), whatever the trainer's own flag, unread beside another.
func start_trainer(id: Variant, options := {}) -> StringName:
	var ids: Array = [id]
	for key: String in ["with", "third"]:
		if not str(options.get(key, "")).is_empty():
			ids.append(options[key])
	var cap := int(options.get("max_level", 0))
	var team: Array = options.get("team", party.all() if party != null else [])
	if cap > 0:
		team = team.map(func(pokemon: WgPokemon) -> WgPokemon: return _BattleCap.copy(pokemon, cap))
	var setup := WgBattleSetup.wild(team, [])
	setup.kind = &"trainer"
	for index in ids.size():
		var trainer := _trainer_of(ids[index])
		var made: Array[WgPokemon] = []
		if trainer != null and maker != null:
			made = trainer.make_party(maker)
		if made.is_empty():
			setup.trainers.clear()
			break
		setup.trainers.append(trainer)
		setup.trainer_bags.append(trainer.bag.duplicate())
		for pokemon in made:
			_BattleCap.capped(pokemon, cap)
		setup.sides[1].append_array(made)
		for _at in made.size():
			setup.trainer_indexes[1].append(index)
	var able := setup.sides[0].any(
		func(pokemon: WgPokemon) -> bool: return not pokemon.is_egg() and pokemon.hp > 0
	)
	for key: String in ["ally", "second_ally"]:
		var ally_id: Variant = options.get(key, "")
		if not str(ally_id).is_empty():
			ids.append(ally_id)
			able = able and _add_ally(setup, ally_id, cap)
	if setup.trainers.is_empty() or not able:
		log.warn(
			&"battle",
			(
				"no battle against trainer %s: unknown, no Pokémon, or none able in the party"
				% " and ".join(PackedStringArray(ids.map(_trainer_name)))
			)
		)
		return &""
	var foes := setup.trainers.size()
	setup.triple = (
		foes == 3 or setup.allies.size() == 2 or (foes == 1 and setup.trainers[0].triple)
	)
	setup.double = ids.size() > 1 or setup.trainers[0].double
	_BattleRotation.set_up(setup, options, ids, log)
	setup.offers_switch = offers_switch
	setup.can_flee = false
	setup.can_lose = bool(options.get("can_lose", false))
	setup.ally_can_win = bool(options.get("ally_can_win", false))
	setup.battle_script = options.get("battle_script") as WgBattleScript
	var own_script: GDScript = null
	for trainer: WgTrainer in setup.trainers + setup.allies:
		own_script = trainer.battle_script if trainer.battle_script != null else own_script
	if setup.battle_script == null and own_script != null:
		setup.battle_script = own_script.new() as WgBattleScript
	experience_rules(setup)
	if cap > 0:
		setup.experience = false
	catch_rules_of(setup)
	var battle := create(setup)
	battle.seed_all(_rng.randi())
	return await play(battle, StringName(str(options.get("music", ""))))


## The trainer `id` names: itself if one described by hand, else the
## game's of that id; null if none.
func _trainer_of(id: Variant) -> WgTrainer:
	if id is WgTrainer:
		return id
	return trainers.find(StringName(str(id))) if trainers != null else null


## How the log names the trainer `id` names.
static func _trainer_name(id: Variant) -> String:
	return str((id as WgTrainer).name) if id is WgTrainer else str(id)


## The trainers who fight beside the player in the wild, as the `battle`
## config's `wild_ally_variable` and `wild_second_ally_variable` name them
## now: the first's id, the second's, each empty for none.
func wild_allies() -> Array[StringName]:
	var rules := config()
	var named: Array[StringName] = []
	for variable: String in [rules.wild_ally_variable, rules.wild_second_ally_variable]:
		# None named: no story, an unset value, 0.
		var value := int(story.value(StringName(variable))) if story != null else 0
		named.append(StringName(rules.wild_ally_format % value) if value > 0 else &"")
	return named


## Puts the trainer `id` names beside the player in `setup` (step 8): its
## Pokémon made fresh after the party's, at most at level `cap`, its bag a
## copy; false if it is unknown or has none.
func _add_ally(setup: WgBattleSetup, id: Variant, cap := 0) -> bool:
	var ally := _trainer_of(id)
	var made: Array[WgPokemon] = []
	if ally != null and maker != null:
		made = ally.make_party(maker)
	if made.is_empty():
		return false
	for pokemon in made:
		_BattleCap.capped(pokemon, cap)
	setup.allies.append(ally)
	setup.ally_bags.append(ally.bag.duplicate())
	var owners := setup.trainer_indexes[0]
	while owners.size() < setup.sides[0].size():
		owners.append(0)
	setup.sides[0].append_array(made)
	for _at in made.size():
		owners.append(setup.allies.size())
	return true


## The wild Pokémon an encounter's entry says (`{species, form, level,
## shiny_rate, gender, nature, held_item}`, `shiny` forcing it); null if
## none can be made.
func _wild_pokemon(found: Dictionary) -> WgPokemon:
	if found.get("pokemon") is WgPokemon:
		return found["pokemon"]
	if maker == null or not found.has("species"):
		return null
	var species := StringName(str(found["species"]))
	var options := {
		"form": maker.group_form(species, int(found.get("form", 0))),
		"gender": int(found.get("gender", WgPokemon.Gender.NONE))
	}
	for key: String in ["shiny_rate", "shiny", "nature", "held_item"]:
		if found.has(key):
			options[key] = found[key]
	return maker.make(species, int(found.get("level", 1)), options)


## Sets `setup`'s experience rules (step 3): the `battle` config's flags,
## the Exp. Share in the bag, the EV limits of the `pokemon` config, and
## whether a Pokémon would evolve now (the party's `evolution_of`).
func experience_rules(setup: WgBattleSetup) -> void:
	var rules := config()
	setup.experience = not _flag(rules.no_experience_flag)
	setup.scaled_experience = _flag(rules.scaled_experience_flag)
	setup.hard_experience = _flag(rules.hard_experience_flag)
	setup.exp_share = (
		bag != null
		and not rules.exp_share_item.is_empty()
		and bool(bag.has(StringName(rules.exp_share_item)))
	)
	if party != null:
		var found := party
		setup.evolves = func(pokemon: WgPokemon) -> bool:
			return not found.evolution_of(pokemon).is_empty()
	if maker != null:
		var limits := maker.config()
		setup.ev_limits.assign([limits.max_ev, limits.max_ev_total])


## Sets what `setup`'s balls read (step 4): the player's name, the
## no-catch flag, a rod's encounter (`found`'s `tool`, a rod of the
## `encounters` config), the `battle` config's conditions (a cave, surfing,
## night), the Pokédex's count and its caught species.
func catch_rules_of(setup: WgBattleSetup, found := {}) -> void:
	var rules := config()
	setup.player = str(player.name) if player != null else ""
	setup.no_catch = _flag(rules.no_catch_flag)
	var tool := str(found.get("tool", ""))
	setup.fishing = (
		not tool.is_empty() and encounters != null and encounters.config().rod_bites.has(tool)
	)
	setup.in_cave = _holds(rules.cave_condition)
	setup.surfing = _holds(rules.surfing_condition)
	setup.night = _holds(rules.night_condition)
	if pokedex != null:
		setup.caught_count = pokedex.caught_count()
		var dex := pokedex
		setup.caught = func(species: StringName) -> bool: return dex.is_caught(species)


## A warp or a reload: the background an event chose is forgotten, unless
## the `battle` config's `background_kept_condition` holds.
func forget_background() -> void:
	if not _holds(config().background_kept_condition):
		background = null


func _holds(condition: String) -> bool:
	return story != null and not condition.is_empty() and story.check(condition)


## What the player loses on a defeat (step 3): the `battle` config's
## `payout` for the trainer's badges times the party's highest level, at most the
## money they hold, taken from the bag. The reference takes the level of
## the Pokémon last on the field; the main games, the highest.
func lose_money() -> int:
	var rules := config()
	var badges := player.badge_count() if player != null else 0
	var rate: int = rules.payout[mini(badges, rules.payout.size() - 1)]
	var highest := 0
	for pokemon: WgPokemon in party.all() if party != null else []:
		if not pokemon.is_egg():
			highest = maxi(highest, pokemon.level)
	var held: int = int(bag.money) if bag != null else 0
	var lost := clampi(rate * highest, 0, held)
	if bag != null and lost > 0:
		bag.spend(lost)
	return lost


## Where a defeat sends the player (step 3): `{map, cell}` from the `battle`
## config's return variables; empty if none is set (map 0 or unknown).
func return_point() -> Dictionary:
	var rules := config()
	if maps == null or rules.return_map_variable.is_empty():
		return {}
	var number := int(_value(rules.return_map_variable))
	if number <= 0:
		return {}
	var map: StringName = maps.map_of_number(number)
	if map.is_empty():
		log.warn(
			&"battle",
			(
				(
					"no map numbered %d to go back to after a defeat: give it in "
					+ "the map config's numbers"
				)
				% number
			)
		)
		return {}
	return {
		"map": map,
		"cell": Vector2i(int(_value(rules.return_x_variable)), int(_value(rules.return_y_variable)))
	}


## Plays `battle` on the battle screen, behind its transition, to its end;
## its result. The `battle_start` sound plays first, on the map. The
## battle music plays from its start: a wild one's, the one an event chose,
## else the `audio` config's `wild_battle`; a trainer's (step 7c), `music`,
## else the trainer's, else `trainer_battle`. The map's music and ambience
## come back after. The foes knocked out count as defeated. A
## battle lost, unless it may be, costs money and sends the player to the
## return point (`_send_back()`), or with none heals the party where the
## player stands; one that may be lost leaves it as it is, as the
## reference. After a battle won or fled, who gained a level evolves. Its
## transition is the `battle` config's `transition_variable`'s, if it has
## one; the player's picture its own, else `player_picture()`'s; its
## background the one an event chose (`background`), else the map's. A
## trainer's first Pokémon comes without a ball while the `battle`
## config's `no_ball_flag` is on, which it clears.
func play(battle: WgBattle, music := &"") -> StringName:
	playing = true
	var result: StringName = await _play(battle, music)
	playing = false
	return result


func is_playing() -> bool:
	return playing


func _play(battle: WgBattle, music: StringName) -> StringName:
	if screens == null or str(screens.scene_path(&"battle")).is_empty():
		log.warn(&"battle", "no battle screen: the battle is not played")
		return &""
	if nuzlocke != null:
		nuzlocke.prepare(battle.setup)
	if audio != null:
		audio.play(&"battle_start")
		audio.memorize()
		var chosen: Dictionary = audio.battle_music if audio.battle_music is Dictionary else {}
		var trainer: WgTrainer = (
			battle.setup.trainers[0] if not battle.setup.trainers.is_empty() else null
		)
		if trainer != null:
			if music.is_empty():
				music = trainer.music
			if music.is_empty():
				audio.play(&"trainer_battle")
			else:
				audio.play_music(music)
		elif chosen.is_empty():
			audio.play(&"wild_battle")
		else:
			audio.play_music(
				StringName(str(chosen.get("name", ""))),
				float(chosen.get("volume", 1.0)),
				float(chosen.get("pitch", 1.0))
			)
	if not battle.setup.trainers.is_empty() and _flag(config().no_ball_flag):
		battle.setup.foe_without_ball = true
		story.clear_flag(StringName(config().no_ball_flag))
	var chosen_transition := config().transition_variable
	if not chosen_transition.is_empty():
		battle.setup.transition = int(_value(chosen_transition))
	if battle.setup.player_picture == null:
		battle.setup.player_picture = player_picture(battle)
	if battle.setup.substitute_front == null:
		battle.setup.substitute_front = _paths.texture(config().substitute_front)
	if battle.setup.substitute_back == null:
		battle.setup.substitute_back = _paths.texture(config().substitute_back)
	var transition: WgBattleTransition = null
	if not str(screens.scene_path(&"battle_transition")).is_empty():
		transition = screens.open(&"battle_transition", {"battle": battle}) as WgBattleTransition
	if transition != null and not transition.is_closed():
		await transition.run()
	if battle.setup.player.is_empty() and player != null:
		battle.setup.player = str(player.name)
	var shown := _BattleScenery.fill(self, battle.setup)
	var point := return_point()
	var screen := (
		screens.open(
			&"battle",
			{
				"battle": battle,
				"background": shown,
				"player": str(player.name) if player != null else "",
				"lose_money": lose_money,
				"sent_away": not point.is_empty()
			}
		)
		as WgBattleScreen
	)
	if transition != null and not transition.is_closed():
		transition.close()
	if screen != null and not screen.is_closed():
		await screen.run()
		# Freed as the game quits: nothing more, the battle let go.
		if screen.is_freed():
			return &""
	_count_defeated(battle)
	if nuzlocke != null:
		nuzlocke.after(battle)
	if not battle.result.is_empty():
		_mark_result(battle.result)
		ended.emit(battle.result)
	if battle.prize > 0 and bag != null:
		bag.add_money(battle.prize)
	var blacked_out := battle.result == &"lost" and not battle.setup.can_lose
	# Before the player is sent back: what it was doing ends there (the ride
	# gets it off its bike).
	if blacked_out and hooks != null:
		hooks.run(&"blacked_out", [battle])
	if audio != null:
		audio.restore()
	if blacked_out and not point.is_empty():
		await _send_back(point)
	_BattleGrowth.finish(battle, party)
	# After a defeat none is able, healed after: none evolves. Over the
	# battle, as the reference's: from it to each evolution, then the map.
	await _evolve(battle)
	if screen != null and not screen.is_closed():
		screen.close()
	if blacked_out and point.is_empty():
		party.heal()
	return battle.result


## Each foe knocked out counts as defeated in the Pokédex and beaten for
## the quests; a foe caught, as beaten (step 4); each foe that fought, as
## seen.
func _count_defeated(battle: WgBattle) -> void:
	for foe: WgBattler in battle.sides[1]:
		# Seen once it fought, as the reference counts it for the quests.
		if foe == battle.caught or foe.last_battle_turn >= 0:
			_record(&"see_pokemon", foe.pokemon.species)
		if foe == battle.caught:
			_record(&"beat_pokemon", foe.pokemon.species)
		elif not foe.is_alive() and foe.last_battle_turn >= 0:
			if pokedex != null:
				pokedex.defeat(foe.pokemon.species)
			_record(&"beat_pokemon", foe.pokemon.species)


## Turns on the `battle` config's flag for `result` and off the others
## listed: a list branches on how the battle ended.
func _mark_result(result: StringName) -> void:
	if story == null:
		return
	var flags := config().result_flags
	for flag: String in flags.values():
		story.clear_flag(StringName(flag))
	var marked := str(flags.get(str(result), ""))
	if not marked.is_empty():
		story.set_flag(StringName(marked))


## Counts `target` (a species, or the Pokémon) toward the quests.
func _record(kind: StringName, target: Variant) -> void:
	if quests != null:
		quests.record(kind, target)


## The Pokédex is open: its config's `condition` holds (feature 13). A
## caught Pokémon's entry shows then.
func dex_shows() -> bool:
	if pokedex == null:
		return false
	var condition := pokedex.config().condition
	return condition.is_empty() or story != null and story.check(condition)


## Keeps the Pokémon `battle` caught (step 4), its battle written back: what
## its ball does (its data's `caught_friendship`, `caught_heal`), its ball,
## when and at what level it was caught; then the party receives it, else a
## box (`Wildgrass.party.receive`: `{where, box}`). Counted for the quests.
func keep_caught(battle: WgBattle) -> Dictionary:
	if battle.caught == null or party == null:
		return {"where": &"none", "box": -1}
	var pokemon := battle.caught.pokemon
	var ball := battle.caught_ball
	if ball != null:
		pokemon.ball = ball.id
		if ball.data.has("caught_friendship"):
			pokemon.friendship = int(ball.data["caught_friendship"])
		if bool(ball.data.get("caught_heal", false)):
			pokemon.heal()
	pokemon.caught_at = (
		int(maker.now.call()) if maker != null else int(Time.get_unix_time_from_system())
	)
	pokemon.caught_level = pokemon.level
	var kept := party.receive(pokemon)
	# The Pokémon itself: a quest may ask for its level, its nature, its types.
	_record(&"catch_pokemon", pokemon)
	return kept


## A defeat sends the player to `point`, facing up, under the battle
## screen still black; the wild encounters' countdowns are drawn again; the
## `defeat_common_event` starts (it heals the party, as the reference's).
## The event list that started the battle stops, the main one or a
## parallel one (its run's `meet()`): the reference's goes on, its
## event forgotten, where the player was sent.
func _send_back(point: Dictionary) -> void:
	if events != null:
		events.sent_back += 1
		if events.main != null and events.main.is_running():
			events.main.finish()
	await maps.transfer(point["map"], point["cell"], Vector2i.UP, &"none", 0.0)
	if encounters != null:
		encounters.redraw()
	var common := config().defeat_common_event
	if events != null and common > 0:
		events.start_common(common)


## Each Pokémon that gained a level in `battle`, or whose count may make it
## evolve, and is able evolves if it can, as the reference's: after a
## battle won or fled (feature 29's screen, over the battle's, which
## closes with the last).
func _evolve(battle: WgBattle) -> void:
	if party == null:
		return
	for pokemon in battle.leveled:
		if not pokemon.is_alive() or not party.all().has(pokemon):
			continue
		var evolution: Dictionary = party.evolution_of(pokemon)
		if not evolution.is_empty():
			await party.evolve(pokemon, evolution)


func _flag(name: String) -> bool:
	return story != null and not name.is_empty() and bool(story.has(StringName(name)))


## The player's picture from behind for `battle`, read as it starts: the
## `battle` config's `player_picture`, passed through the
## `battle_player_picture` hook (`(picture, battle) -> picture`), as the
## player's look may have changed since. Null: none.
func player_picture(battle: WgBattle) -> Texture2D:
	var picture := _paths.texture(config().player_picture)
	return hooks.filter(&"battle_player_picture", picture, [battle]) as Texture2D


func _value(name: String) -> Variant:
	if story == null or name.is_empty():
		return 0
	var found: Variant = story.value(StringName(name))
	return found if found != null else 0


## Makes `script` (a `WgMoveProcedure`) the procedure of that name; a game's
## wins over the engine's.
func register_procedure(name: StringName, script: GDScript) -> void:
	_scripts[name] = script
	_made.erase(name)


## True if the engine has the procedure `name` (empty: `basic`): the AI
## never picks a move without its own (step 7b).
func has_procedure(name: StringName) -> bool:
	return name.is_empty() or _scripts.has(name)


## Makes `weighing` how the AI weighs a move of procedure `procedure` from
## AI level `level` (step 7b, `ai_weighing.gd`): `{weigh, effectiveness,
## power, always}`, `weigh` being `func(battle, move, user, target) ->
## float`. Another of the same level is replaced; an empty one takes it
## away.
func register_ai_weighing(procedure: StringName, weighing: Dictionary, level: int) -> void:
	var known: Array = _ai_weighings.get(procedure, [])
	var entries := known.filter(func(entry: Dictionary) -> bool: return entry["level"] != level)
	if not weighing.is_empty():
		entries.append({"level": level, "weighing": weighing})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["level"] > b["level"])
	_ai_weighings[procedure] = entries


## The weighing of procedure `procedure` at AI level `level`: the one of
## the highest level not above it; empty, the default.
func ai_weighing_of(procedure: StringName, level: int) -> Dictionary:
	for entry: Dictionary in _ai_weighings.get(procedure, []):
		if entry["level"] <= level:
			return entry["weighing"]
	return {}


## Makes `script` the effect of an ability (`kind` `ability`, a
## `WgAbilityEffect`) or a held item (`item`, a `WgItemEffect`) of that
## symbol; a game's wins over the engine's.
func register_effect(kind: StringName, symbol: StringName, script: GDScript) -> void:
	if _effects.has(kind):
		_effects[kind][symbol] = script


## The effect of an ability or a held item (`kind` `ability` or `item`);
## null if none: it does nothing in battle, as the reference's.
func effect_script(kind: StringName, symbol: StringName) -> GDScript:
	var known: Dictionary = _effects.get(kind, {})
	return known.get(symbol) as GDScript


## `move`'s procedure. One the engine does not have is logged once: with
## power, the move hits as `basic`; without, it fails. The reference does
## nothing, silently.
func procedure_for(move: WgMove) -> WgMoveProcedure:
	var name := move.effect if not move.effect.is_empty() else &"basic"
	if not _scripts.has(name):
		if not _warned.has(name):
			_warned[name] = true
			log.warn(
				&"battle",
				(
					"no move procedure '%s' yet (%s): %s"
					% [name, move.id, "it hits as basic" if move.power > 0 else "it fails"]
				)
			)
		name = &"basic" if move.power > 0 else &"failing"
		if name == &"failing" and not _made.has(name):
			_made[name] = _Failing.new()
	if not _made.has(name):
		_made[name] = _scripts[name].new()
	return _made[name]
