## Instruct's mark (design 41, batch 15), as the reference's: its holder is
## to use its last move again, so Fake Out and First Impression fail
## (`usable()` of `WgMoveProcedure`); gone once it used a move.
extends WgBattleEffect

var _uses := 0


func _init(battler: WgBattler) -> void:
	name = &"instruct"
	_uses = battler.history.size()


func on_post_action_event(_battle: WgBattle) -> void:
	if holder.history.size() > _uses:
		kill()
