## Dark Aura, Fairy Aura and Aura Break (design 41, batch 31), as the
## reference's: as its holder comes in, its banner and its words. It
## reaches allies (`reaches_allies()`): each one asked about a move, its
## holder's or an ally's on the field, multiplies a Dark move's power by
## 1.33 while any Pokémon of the battle has Dark Aura, a Fairy move's while
## any has Fairy Aura; 0.75 instead while any has Aura Break. Any: either
## side, on the field or not.
extends WgAbilityEffect

## Its words as its holder comes in.
const WORDS: Dictionary[StringName, String] = {
	&"dark_aura": "wg.battle.dark_aura",
	&"fairy_aura": "wg.battle.fairy_aura",
	&"aura_break": "wg.battle.aura_break",
}
## The aura each type's moves need.
const AURAS: Dictionary[StringName, StringName] = {
	&"dark": &"dark_aura",
	&"fairy": &"fairy_aura",
}
const STRENGTHENED := 1.33
const BROKEN := 0.75


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say(WORDS[name], {"pokemon": holder.name()}, holder)


func base_power_multiplier(
	_user: WgBattler, _target: WgBattler, move: WgMove, _power: int
) -> float:
	var battle := current_battle
	var aura: StringName = AURAS.get(move.type, &"")
	if battle == null or aura.is_empty() or not _anyone_has(battle, aura):
		return 1.0
	return BROKEN if _anyone_has(battle, &"aura_break") else STRENGTHENED


func reaches_allies() -> bool:
	return true


## True if a Pokémon of `battle`, either side, on the field or not, has
## `ability`, as the reference's.
static func _anyone_has(battle: WgBattle, ability: StringName) -> bool:
	for side: Array in battle.sides:
		for battler: WgBattler in side:
			if battler.ability == ability:
				return true
	return false
