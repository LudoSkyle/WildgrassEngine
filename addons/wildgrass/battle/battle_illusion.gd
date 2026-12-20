## Illusion (design 41, batch 41), as the reference's: its holder comes out
## as the last Pokémon of its trainer's party still standing (`illusion` of
## `battler.gd`): its name, gender, picture, cry and ball, its own types,
## stats and moves kept. It wears off as its holder leaves the field or
## faints, unsaid (`revert()` of `battle_transform.gd`), as a move of
## another hurts it, and as its ability changes. Each takes the battle.
extends RefCounted

const _BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")

const ABILITY := &"illusion"


## `battler`, coming out, takes its illusion if its own ability is
## Illusion: the last of its trainer's party standing (no egg), unless
## that one is on the field (itself, the last, is: it is placed first); a
## `form` event shows it, before the words sending it out.
static func take(battle: WgBattle, battler: WgBattler) -> void:
	if battler.pokemon.ability != ABILITY:
		return
	var last: WgBattler = null
	for other: WgBattler in battle.sides[battler.side]:
		if (
			other.trainer_index == battler.trainer_index
			and other.is_alive()
			and not other.pokemon.is_egg()
		):
			last = other
	if last.on_field():
		return
	battler.illusion = last.pokemon
	battle.events.append(_BattleTransform.look(battler))


## `target` hurt by `move` of `user`, another, and standing: its illusion
## wears off (`wore_off()`). Fainted, it has gone already.
static func after_blow(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler) -> void:
	if target.illusion != null and move != null and user != target:
		wore_off(battle, target)


## `battler`'s illusion wears off, said: its banner (its ability as it is
## now, as the reference's), its own picture, then "{pokemon}'s illusion
## wore off!" (19:478); nothing without one.
static func wore_off(battle: WgBattle, battler: WgBattler) -> void:
	if battler.illusion == null:
		return
	battler.illusion = null
	var banner := WgBattleEvent.of(&"ability", battler)
	banner.what = battler.ability
	battle.events.append(banner)
	battle.events.append(_BattleTransform.look(battler))
	battle.say("wg.battle.illusion_off", {"pokemon": battler.name()}, battler)
