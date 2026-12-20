## Healer (design 41, batch 39), as the reference's: at the end of a turn,
## its holder standing, each ally next to it with a status is cured 3 times
## in 10 (drawn only for one with a status), the holder's banner then the
## cure's words.
extends WgAbilityEffect

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")

## Its draw keeps the status when the number drawn is under this.
const KEPT_BELOW := 0.70


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	for ally in _BattleTargets.near(holder, battle.allies_of(holder)):
		if ally.status.is_empty() or battle.random.randf() < KEPT_BELOW:
			continue
		show_banner(battle)
		battle.cure(ally, true)
