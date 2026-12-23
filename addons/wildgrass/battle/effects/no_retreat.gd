## No Retreat's (spec MOV-439), as the reference's: its holder can neither
## run away nor switch out, by its own move. Baton Pass passes
## nothing of it: its user is gone.
extends "res://addons/wildgrass/battle/effects/held.gd"


func _init(by: WgBattler) -> void:
	super(by)
	name = &"no_retreat"
