## Dragon Cheer on an ally of its user (spec MOV-437): a Focus Energy, so
## that neither adds to the other, of one critical stage, two on a Dragon
## type, read once as it lands; passed on with its stages.
extends "res://addons/wildgrass/battle/effects/focus_energy.gd"

## The type it cheers most.
const CHEERED := &"dragon"


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	stages = 2 if battler.has_type(CHEERED) else 1
