## What each step of the player on the map does to the party: poison
## wears a poisoned Pokémon down, walking makes the party friendlier. The
## steps counted are the ones the day care counts (`traveller_stepped`'s
## `counted`): none while a script runs, a message shows, a screen is open
## or the player slides, as the reference's. The engine holds one
## (`Wildgrass.field_steps`), its count of steps kept in the save.
##
## Poison follows the `party` config: every `poison_steps` steps each
## poisoned Pokémon loses its `poison_damage`; brought down to 1 HP it is
## cured (the fourth generation's and the reference's), or knocked out at 0
## while `poison_faint_flag` holds (the first three generations'). What
## happened plays at the step's end (`play()`, from the walkers): a sound,
## a flash, then a message for each Pokémon cured or knocked out. The last
## Pokémon able knocked out, the player blacks out as from a wild battle
## lost (the first three generations'): the money dropped, the player sent
## back to its return point.
class_name WgFieldSteps
extends RefCounted

## How the screen shakes as poison hurts, as the reference's: power 1, the
## fastest, for 2 of RPG Maker's frames.
const SHAKE_POWER := 1
const SHAKE_SPEED := 9
const SHAKE_SECONDS := 2.0 / 60.0
## The flash fades over 20 of RPG Maker's frames, as the reference's.
const FLASH_SECONDS := 20.0 / 60.0
## One chance in this many that a walk's friendship is gained.
const FRIENDSHIP_CHANCE := 2
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _BattleDefeat := preload("res://addons/wildgrass/battle/battle_defeat.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")

## The text said of a Pokémon cured of poison at 1 HP.
var cured_text := "wg.poison.cured"
## The text said of a Pokémon knocked out by poison.
var fainted_text := "wg.poison.fainted"
## What is said as poison knocks the last Pokémon able out, in order, as
## a wild battle lost (`{player}`, `{money}`).
var lost_texts: Array[String] = [
	"wg.battle.lost.no_more", "wg.battle.lost.dropped", "wg.battle.lost.blacked_out"
]
## The party walked with.
var party: WgPartyService
## Buries the knocked out while the Nuzlocke mode is on; null: none.
var nuzlocke: WgNuzlockeService
## Holds `poison_faint_flag`; null: never set.
var story: WgStoryService
var dialogue: WgDialogueService
## Plays the `poison` sound; null: silent.
var audio: WgAudioService
## Flashes and shakes as poison hurts; null: neither.
var screen: WgScreenService
## Takes the money a defeat costs, runs the `blacked_out` hook and sends
## the player back, as a battle lost; null: the party is healed where it
## stands. Held weakly: the battles service leads back to the walkers,
## which hold the field steps.
var battles: WgBattlesService:
	get:
		return _battles.get_ref() if _battles != null else null
	set(value):
		_battles = weakref(value) if value != null else null
## Draws whether a walk's friendship is gained.
var random := RandomNumberGenerator.new()
## The steps counted so far.
var steps := 0

var _config: _ConfigRegistry
var _battles: WeakRef
## Poison hurt on a step not played yet.
var _hurt := false
## What poison did not played yet, in order: `{"text", "pokemon"}`.
var _said: Array[Dictionary] = []
## Poison knocked the last Pokémon able out, not played yet.
var _blacked_out := false


func _init(party_service: WgPartyService, config_registry: _ConfigRegistry) -> void:
	party = party_service
	_config = config_registry


## A step of the player ended (`traveller_stepped`): one `counted` adds to
## the count; on each `friendship_steps`th, one time in two, each Pokémon
## of the party not an egg gains friendship; on each `poison_steps`th, the
## poisoned are hurt.
func step(counted: bool) -> void:
	if not counted or party == null:
		return
	steps += 1
	var party_config := party.config()
	if party_config.friendship_steps > 0 and steps % party_config.friendship_steps == 0:
		if random.randi_range(1, FRIENDSHIP_CHANCE) == 1:
			_befriend(party_config)
	if party_config.poison_steps > 0 and steps % party_config.poison_steps == 0:
		_poison(party_config)


## True while what poison did on a step waits to be played (`play()`).
func has_news() -> bool:
	return _hurt


## Plays what poison did, a coroutine: the `poison` sound, the flash and
## the shake once, then each Pokémon cured or knocked out said in turn.
## The last one able knocked out, the player blacks out: the `lost_texts`
## said with the money lost (`battles.lose_money()`), the `blacked_out`
## hook run (given null: no battle), then the player sent back to the
## return point through a fade, the `defeat_common_event` started, as a
## battle lost; no return point, the party healed. True if so: nothing
## more plays on that step.
func play() -> bool:
	if not _hurt:
		return false
	_hurt = false
	if audio != null:
		audio.play(&"poison")
	if screen != null:
		screen.flash(party.config().poison_flash, FLASH_SECONDS)
		screen.shake_screen(SHAKE_POWER, SHAKE_SPEED, SHAKE_SECONDS)
	while not _said.is_empty():
		var said: Dictionary = _said.pop_front()
		if dialogue != null:
			await dialogue.say(said["text"], {"values": {"pokemon": said["pokemon"]}})
	if not _blacked_out:
		return false
	_blacked_out = false
	await _black_out()
	return true


## The `field_steps` part of a saved game: the steps counted.
func state() -> Dictionary:
	return {"steps": steps}


func restore(saved: Dictionary) -> void:
	steps = maxi(int(saved.get("steps", 0)), 0)
	_hurt = false
	_said.clear()
	_blacked_out = false


## A new game: no step counted.
func reset() -> void:
	restore({})


## Each Pokémon of the party not an egg gains the config's
## `walking_friendship` for its friendship (under 100, under 200, from
## 200), as at a level gained in battle: times its held item's factor
## (the `battle` config's `friendship_items`), rounded down, plus its
## ball's bonus (`friendship_balls`).
func _befriend(party_config: WgPartyConfig) -> void:
	var gains := party_config.walking_friendship
	var battle_config := _config.get_config(&"battle") as WgBattleConfig
	for pokemon: WgPokemon in party.all():
		if pokemon.is_egg():
			continue
		var bracket := 0 if pokemon.friendship < 100 else (1 if pokemon.friendship < 200 else 2)
		var gained: int = gains[bracket]
		if battle_config != null:
			gained = _BattleExperience.friendship_gained(
				battle_config, gained, pokemon.ball, pokemon.held_item
			)
		pokemon.friendship += gained


## Each poisoned Pokémon of the party whose ability is not spared loses its
## status' damage; down to 1 HP or below, it is cured at 1 HP, or knocked
## out while the faint flag holds, the Nuzlocke mode burying it; none
## left able but eggs, the player blacks out.
func _poison(party_config: WgPartyConfig) -> void:
	var faints := (
		story != null
		and not party_config.poison_faint_flag.is_empty()
		and story.has(StringName(party_config.poison_faint_flag))
	)
	var knocked_out := false
	for pokemon: WgPokemon in party.all():
		if pokemon.is_egg() or pokemon.hp <= 0:
			continue
		if not party_config.poison_damage.has(String(pokemon.status)):
			continue
		if String(pokemon.ability) in party_config.poison_spared:
			continue
		_hurt = true
		var left := pokemon.hp - maxi(party_config.poison_damage[String(pokemon.status)], 0)
		if faints:
			pokemon.set_hp(left)
			if pokemon.hp <= 0:
				knocked_out = true
				WgTemporaryForms.settle(pokemon)
				_said.append({"text": fainted_text, "pokemon": pokemon.display_name()})
		elif left <= 1:
			pokemon.set_hp(1)
			pokemon.status = &""
			pokemon.status_count = 0
			_said.append({"text": cured_text, "pokemon": pokemon.display_name()})
		else:
			pokemon.set_hp(left)
	if knocked_out and nuzlocke != null:
		nuzlocke.bury()
	if knocked_out and _none_able():
		_blacked_out = true
	if _hurt:
		party.changed.emit()


## True if no Pokémon of the party but an egg has HP left.
func _none_able() -> bool:
	for pokemon: WgPokemon in party.all():
		if not pokemon.is_egg() and pokemon.hp > 0:
			return false
	return true


## The player blacks out (`play()`): as a wild battle lost.
func _black_out() -> void:
	var money := battles.lose_money() if battles != null else 0
	var player := battles.player if battles != null else null
	var values := {"player": str(player.name) if player != null else "", "money": money}
	for text: String in lost_texts:
		if dialogue != null:
			await dialogue.say(text, {"values": values})
	# Before the player is sent back: what it was doing ends there (the ride
	# gets it off its bike).
	if battles != null and battles.hooks != null:
		battles.hooks.run(&"blacked_out", [null])
	var point := battles.return_point() if battles != null else {}
	if point.is_empty():
		party.heal()
		return
	await _BattleDefeat.send_back(battles, point, &"fade")
