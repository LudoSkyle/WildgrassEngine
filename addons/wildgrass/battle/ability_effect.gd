## An ability in battle (feature 33, step 6): the effect of its battler's
## ability, made by the battle when first asked and made again when the
## ability changes. It never counts down. `name` is the ability.
class_name WgAbilityEffect
extends WgBattleEffect


## Shows its banner: its battler's name and the ability's, as the
## reference's `show_ability`; the screen doesn't wait for it.
func show_banner(battle: WgBattle) -> void:
	var event := WgBattleEvent.of(&"ability", holder)
	event.what = name
	battle.events.append(event)


## True if it is asked with its holder's allies' effects (`each_effects()`
## of `battle_field.gd`), as the reference's `affect_allies`: an aura,
## Sweet Veil. Its hooks then look at whom they are asked about.
func reaches_allies() -> bool:
	return false
