## Power Trick's mark on its user (design 41, batch 23): its Attack and
## Defense swapped (`swap()`) till it leaves; used again, swapped back and
## the mark gone, as the reference's. Passed by Baton Pass, the one coming
## in swapping its own.
##
## Why: Better than the reference: Baton Pass passes Power Trick, as the
## main games; the reference's swap, kept off its effects, is lost.
extends WgBattleEffect


func _init(battler: WgBattler) -> void:
	name = &"power_trick"
	holder = battler


## `battler`'s Attack and Defense swapped till it leaves (`set_basis()` of
## `battler.gd`).
static func swap(battler: WgBattler) -> void:
	var attack := battler.basis(&"attack")
	battler.set_basis(&"attack", battler.basis(&"defense"))
	battler.set_basis(&"defense", attack)


func on_baton_pass(_battle: WgBattle, to: WgBattler) -> WgBattleEffect:
	swap(to)
	return (get_script() as GDScript).new(to) as WgBattleEffect
