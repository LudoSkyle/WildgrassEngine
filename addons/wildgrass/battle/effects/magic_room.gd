## Magic Room (design 39, batch 6), as the reference's: on the field, every
## battler's item works not (`active_item()` of `battler.gd`); the bag's
## items still do. Counted at the end of each turn; as it ends, or once
## used again, "Magic Room wore off, and held items' effects returned to
## normal!" (18:187).
extends WgBattleEffect


func _init(turns: int) -> void:
	name = &"magic_room"
	counter = turns


func on_held_item_use_prevention() -> bool:
	return true


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.magic_room.ended")
