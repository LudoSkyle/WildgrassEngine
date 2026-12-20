## Tailwind (design 41, batch 26): on a side for `TURNS` turns, the
## end of the turn it came included, as the reference's: the Speed of a
## Pokémon on it doubled (`stat_modifier()`). As it ends, "Your team's
## Tailwind petered out!" (18:148, 149 for the foe's).
extends WgBattleEffect

## Its turns, the end of the turn it came included.
const TURNS := 4

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side: int) -> void:
	name = &"tailwind"
	side = on_side
	counter = TURNS


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


## Asked of its side's Pokémon only (`each_effects()`).
func stat_modifier(stat: StringName) -> float:
	return 2.0 if stat == &"speed" else 1.0


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.tailwind.ended" + ("" if side == 0 else ".foe"))
