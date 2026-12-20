## `reflect_type` (design 41, batch 21), as the reference's: its user takes
## its target's types, a type added after them too; its own typeless: Normal.
## "{pokemon}'s type became the same as {target}'s type!" (19:1095). A
## typeless target, or one of `KEPT` species, changes nothing, unsaid.
extends WgMoveProcedure

## The species whose types are never copied.
const KEPT: Array[StringName] = [&"arceus", &"silvally"]


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var target := targets[0]
	if target.types.is_empty() or target.pokemon.species in KEPT:
		return true
	var own: Array[StringName] = target.types.duplicate()
	own.erase(target.added_type)
	if own.is_empty():
		own.append(&"normal")
	user.set_types(own)
	user.add_type(target.added_type)
	battle.say(
		at_target("wg.battle.reflect_type", target),
		{"pokemon": user.name(), "target": target.name()},
		user
	)
	return true
