## Commander, as the reference's: its holder, of a species of `COMMANDED`, on
## the field with an ally of that one's, as either comes in: its banner,
## "{pokemon} was swallowed by {target} and became {target}'s commander!". It
## is then out of reach and does nothing (`effects/commanding.gd`); its ally's
## five stats rise two stages, and neither can leave the field
## (`effects/commanded.gd`). The ally fainted, it comes back; it fainted, the
## ally stays held, no other commander taking its place.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Commanded := preload("res://addons/wildgrass/battle/effects/commanded.gd")
const _Commanding := preload("res://addons/wildgrass/battle/effects/commanding.gd")

## The species each species commands.
const COMMANDED: Dictionary[StringName, StringName] = {&"tatsugiri": &"dondozo"}
## The stats raised, and by how much.
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]
const STAGES := 2


func reaches_allies() -> bool:
	return true


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with.side != holder.side or not holder.on_field() or not holder.is_alive():
		return
	if commands(holder) or not COMMANDED.has(holder.pokemon.species):
		return
	for ally in battle.allies_of(holder):
		if (
			ally.pokemon.species == COMMANDED[holder.pokemon.species]
			and ally.effect(&"commanded") == null
		):
			_take(battle, ally)
			return


func _take(battle: WgBattle, ally: WgBattler) -> void:
	show_banner(battle)
	# Its own charge is over (Dig).
	for name_of: StringName in [&"forced_move", &"out_of_reach"]:
		var effect := holder.effect(name_of)
		if effect != null:
			effect.kill()
			holder.effects.erase(effect)
	ally.add_effect(_Commanded.new())
	holder.add_effect(_Commanding.new(ally))
	battle.show_reach()
	battle.say("wg.battle.commander", {"pokemon": holder.name(), "target": ally.name()}, holder)
	for stat in STATS:
		_BattleStatuses.change_stage(battle, ally, stat, STAGES, holder)


## True if `battler` commands an ally.
static func commands(battler: WgBattler) -> bool:
	return battler.effect(&"out_of_reach") is _Commanding


## True if `battler`, commanding or commanded, can't leave the field.
static func bound(battler: WgBattler) -> bool:
	return commands(battler) or battler.effect(&"commanded") != null
