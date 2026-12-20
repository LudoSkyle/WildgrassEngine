## The animations of the tables beside the moves' (feature 47): a
## status's, a stat's, a weather's, a terrain's, an effect's `animation`
## event, written where the reference plays it.
extends RefCounted


## Writes an `animation` event of `table`'s row `what` on `battler` (null:
## the screen); none for a Pokémon out of reach, nor a status's behind a
## doll, as the reference's.
static func play(battle: WgBattle, battler: WgBattler, table: StringName, what: StringName) -> void:
	var doll := table == &"statuses" and battler != null and battler.effect(&"substitute") != null
	if doll or battler != null and battler.hidden:
		return
	var event := WgBattleEvent.of(&"animation", battler)
	event.what = what
	event.values = {"table": table}
	battle.events.append(event)
