## `brick_break` (feature 33, step 5d): Brick Break, Psychic Fangs;
## `basic`, its target's side losing its walls (Reflect, Light Screen)
## before the blow, each one's end said once, as the main games. The
## reference breaks them after the blow, and says each one's end twice.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The effects it breaks.
const WALLS: Array[StringName] = [&"reflect", &"light_screen", &"aurora_veil"]


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if not targets.is_empty():
		var side := targets[0].side
		for effect: WgBattleEffect in battle.side_effects[side].duplicate():
			if effect.name in WALLS and not effect.is_dead():
				effect.on_delete(battle)
				battle.side_effects[side].erase(effect)
	return super(battle, user, move, targets)
