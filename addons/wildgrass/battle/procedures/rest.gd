## `rest` (design 39, batch 3), as the reference's: its user falls asleep,
## its status before replaced, then gets all its HP back: "{pokemon} fell
## asleep!", then "{pokemon} slept and became healthy!" (19:306, 638),
## Heal Block or not. Asleep two turns, it acts on the third. It fails,
## "{pokemon} stays awake!" (19:451): with Insomnia, Vital Spirit, Sweet
## Veil, Comatose or Purifying Salt, the ability's banner first; at full HP. On Electric or Misty
## Terrain, it fails with the terrain's words; while a Pokémon makes an
## uproar, "But the uproar kept {pokemon} awake!" (19:709). Heal Block refuses it as a
## move healing (its `heal` flag). As the main games: an ally's Sweet Veil
## and Leaf Guard in the sun make it fail too, and Early Bird keeps its
## user asleep one turn, where the reference's lets it act at once; called
## while its user sleeps (Sleep Talk), "But it failed!", where the
## reference's heals. Asleep and healed, a user holding Chesto Berry eats
## it at once and wakes up; no other berry hears of the sleep, Lum Berry
## neither, as the reference's.
extends WgMoveProcedure

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _Uproar := preload("res://addons/wildgrass/battle/procedures/uproar.gd")

## Its sleep's count: one less at each try to act, it acts at 0.
const TURNS := 3
## The one berry told its holder fell asleep, as the reference's.
const CHESTO := &"chesto_berry"
## The abilities of its user that keep it awake.
const KEEPING_AWAKE: Array[StringName] = [
	&"insomnia", &"vital_spirit", &"sweet_veil", &"comatose", &"purifying_salt"
]


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	# Called while asleep (Sleep Talk): it fails, as the main games.
	if user.status == &"sleep":
		battle.say("wg.battle.failed")
		return false
	var keeper := _keeper(battle, user)
	if keeper != null:
		keeper.show_banner(battle)
		battle.say("wg.battle.rest.stays_awake", {"pokemon": user.name()}, user)
		return false
	if user.hp >= user.max_hp:
		battle.say("wg.battle.rest.stays_awake", {"pokemon": user.name()}, user)
		return false
	var terrain := battle.terrain
	if (
		terrain != null
		and (
			terrain.on_status_prevention(battle, user, &"sleep", user, move)
			== WgBattleEffect.PREVENT
		)
	):
		return false
	if _Uproar.roaring(battle):
		battle.say("wg.battle.uproar.kept_awake", {"pokemon": user.name()}, user)
		return false
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.status = &"sleep"
	user.status_count = TURNS - 1 if user.ability == &"early_bird" else TURNS
	user.status_effect = WgBattle.STATUS_EFFECTS[&"sleep"].new(battle, user)
	var event := WgBattleEvent.of(&"status", user)
	event.what = &"sleep"
	battle.events.append(event)
	_BattleAnimate.play(battle, user, &"statuses", &"sleep")
	battle.say("wg.battle.status.sleep", {"pokemon": user.name()}, user)
	_BattleHealth.heal(battle, user, user.max_hp, "wg.battle.rest.healthy", false)
	var berry := _BattleField.item_of(battle, user)
	if berry != null and berry.name == CHESTO:
		berry.on_post_status_change(battle, &"sleep", user, user, move)
	return true


## The ability keeping `user` awake: its own (`KEEPING_AWAKE`, Leaf Guard
## in the sun), else an ally's Sweet Veil; null if none.
func _keeper(battle: WgBattle, user: WgBattler) -> WgAbilityEffect:
	var own := _BattleField.ability_of(battle, user)
	if own != null:
		if own.name in KEEPING_AWAKE:
			return own
		if own.name == &"leaf_guard" and _BattleField.weather_felt(battle, user) == &"sunny":
			return own
	for ally in battle.allies_of(user):
		var veil := _BattleField.ability_of(battle, ally)
		if veil != null and veil.name == &"sweet_veil":
			return veil
	return null
