## Roost's mark on its user (design 41, batch 27), as the reference's: its
## Flying type gone till the end of the turn, a pure Flying type left a
## Normal one; at the end of the turn, Flying is back.
## Why: Better than the reference: only what Roost took comes back, and
## not over a type change made since (Soak in that turn stays), as the
## main games; the reference puts back its species' types, wiping any
## type change of the battle (Soak, Burn Up, Protean), Flying or not.
extends WgBattleEffect

## The types its holder had (the one added after them apart), and those
## Roost left it.
var _before: Array[StringName] = []
var _after: Array[StringName] = []


func _init(battler: WgBattler) -> void:
	name = &"roost"
	counter = 1
	_before = _own(battler)
	_after.assign(_before.filter(func(type: StringName) -> bool: return type != &"flying"))
	if _after.is_empty():
		_after.append(&"normal")
	_retype(battler, _after)


## Takes Flying away from `battler` for the turn, if it has it.
static func land(battler: WgBattler) -> void:
	if &"flying" in _own(battler):
		battler.add_effect(new(battler))


func on_delete(_battle: WgBattle) -> void:
	if _own(holder) == _after:
		_retype(holder, _before)


## `battler`'s types, the one added after them apart (Trick-or-Treat).
static func _own(battler: WgBattler) -> Array[StringName]:
	var own: Array[StringName] = battler.types.duplicate()
	own.erase(battler.added_type)
	return own


## `battler` takes `types`, the one added after them kept.
static func _retype(battler: WgBattler, types: Array[StringName]) -> void:
	var added := battler.added_type
	battler.set_types(types)
	battler.add_type(added)
