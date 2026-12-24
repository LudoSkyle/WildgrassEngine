## A Safari battle (feature 53, `WgBattleSetup.safari`): the wild Pokémon
## alone on the field, nothing of the player's out. The player throws a
## Safari Ball, a bait or mud, or runs away, at once; `play_turn()` is then
## the Pokémon's answer: it flees, or watches. The rules as the
## reference's; better where it is wrong: the two stages stop at −6 and +6,
## and each throw starts from the species' own catch rate. An object holds
## a battle's two stages (`WgBattle.safari`); the functions take the battle.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")

## The furthest a stage goes, either way.
const MOST := 6
## A catch rate's and a flee rate's bounds.
const RATE_MIN := 1.0
const RATE_MAX := 255.0

## How much easier it is to catch, how much readier to flee: −6 to +6.
var catch_stage := 0:
	set(stage):
		catch_stage = clampi(stage, -MOST, MOST)
var flee_stage := 0:
	set(stage):
		flee_stage = clampi(stage, -MOST, MOST)


## What a stage multiplies its rate by.
static func factor(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


## The species' catch rate `rate` at the catch stage: what a ball starts
## from.
func catch_rate(rate: float) -> float:
	return clampf(rate * factor(catch_stage), RATE_MIN, RATE_MAX)


## How ready `foe` is to flee, out of 255: `(255 − catch rate + base Speed)
## / 2`, at the flee stage.
func flee_rate(foe: WgBattler) -> float:
	var form := foe.pokemon.form_data()
	var speed := int(form.base_stats.get(&"speed", 0)) if form != null else 0
	var base := (RATE_MAX - foe.pokemon.catch_rate() + speed) / 2.0
	return clampf(clampf(floorf(base), RATE_MIN, RATE_MAX) * factor(flee_stage), RATE_MIN, RATE_MAX)


## The wild Pokémon appears; no ability, no weather, nothing sent out.
static func start(battle: WgBattle) -> void:
	battle.scripted(&"prepare")
	_BattleTrainer.challenge(battle)
	var sent := battle._send_first(1)
	if not sent.is_empty():
		_BattleTrainer.came_all(battle, sent)
	battle.scripted(&"on_begin")


## The player's choice, done at once: the Safari Ball (`WgBattleChoice.
## use_item()`; any other item refused), the Bait, the Mud, running away,
## which always works. Any other: none.
static func choose(battle: WgBattle, choice: WgBattleChoice) -> void:
	match choice.kind:
		&"item":
			_throw_ball(battle, choice.item)
		&"bait":
			_lure(battle, &"bait")
			battle.safari.catch_stage += 1
			if _also(battle):
				battle.safari.flee_stage += 1
			else:
				battle.say("wg.battle.safari.eating", _named(battle))
		&"mud":
			_lure(battle, &"mud")
			battle.safari.flee_stage -= 1
			if _also(battle):
				battle.safari.catch_stage -= 1
			else:
				battle.say("wg.battle.safari.angry", _named(battle))
		&"run":
			_BattleChoosing._got_away(battle)


## The wild Pokémon's answer to what was thrown: it flees, the battle over
## (`foe_fled`), or watches.
static func play_turn(battle: WgBattle) -> void:
	var foe := battle.active(1)
	battle._turn_lost = false
	foe.last_battle_turn = battle.turn
	if battle.random.randi_range(0, 254) <= battle.safari.flee_rate(foe):
		_flees(battle)
	else:
		battle.say("wg.battle.safari.watches", _named(battle))


## The Safari Ball `id` thrown, taken from the bag; none left: said, and
## the wild Pokémon flees. One refused as in any battle (no room, a zone
## locked), said: the player chooses again.
static func _throw_ball(battle: WgBattle, id: StringName) -> void:
	var bag := battle.procedures.bag
	var is_ball := String(id) == battle.procedures.safari_config().ball
	if is_ball and (bag == null or not bag.has(id)):
		battle.say("wg.battle.safari.no_balls")
		_flees(battle)
		return
	var refusal := _BattleBag.item_refusal(battle, id) if is_ball else "wg.bag.not_now"
	if not refusal.is_empty():
		battle.say(refusal, {"player": battle.setup.player})
		return
	var ball := _BattleBag.item_of(battle, id)
	if ball.consumed:
		bag.remove(id)
	_BattleChoosing._throw(battle, ball)


## The Bait or the Mud (`what`) thrown at the wild Pokémon, said.
static func _lure(battle: WgBattle, what: StringName) -> void:
	var event := WgBattleEvent.of(&"lure", battle.active(1))
	event.what = what
	battle.events.append(event)
	battle.say("wg.battle.safari.%s" % what, _named(battle))
	battle._turn_lost = true


## Whether the Bait's or the Mud's other effect happens.
static func _also(battle: WgBattle) -> bool:
	var chance := battle.procedures.safari_config().side_effect_chance
	return battle.random.randi_range(0, 99) < roundi(chance * 100.0)


static func _flees(battle: WgBattle) -> void:
	battle.say("wg.battle.safari.flees", _named(battle))
	_BattleEnd.finish(battle, &"foe_fled")


static func _named(battle: WgBattle) -> Dictionary:
	return {"pokemon": battle.active(1).name()}
