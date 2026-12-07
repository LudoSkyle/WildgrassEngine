## A type of its holder hit as a neutral one (feature 33, step 5c), until
## it leaves the field: identified (Foresight: Normal and Fighting moves
## hit its Ghost type; its evasion raised no longer counts), or grounded
## (Smack Down: Ground moves hit its Flying type).
extends WgBattleEffect

## Its holder's type hit ×1, and the move types that hit it so.
var defending: StringName
var attacking: Array[StringName] = []


func _init(effect_name: StringName, type: StringName, by: Array[StringName]) -> void:
	name = effect_name
	defending = type
	attacking = by


func type_factor(type: StringName, defending_type: StringName) -> float:
	return 1.0 if defending_type == defending and type in attacking else -1.0
