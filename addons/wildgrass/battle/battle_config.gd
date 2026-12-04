## The `battle` config (feature 33): the numbers of the battles' formulas.
## The defaults are the reference's; a game may take the main games' (in
## brackets) or its own.
class_name WgBattleConfig
extends WgConfig

@export_group("Damage")
## The random factor, in percent: drawn from `random_min` to `random_max`.
@export var random_min := 85
@export var random_max := 100
## Same type attack bonus.
@export var stab := 1.5
## A critical hit's chance by its stage, out of 100 000; past the last
## stage, the last (the main games': 4167, 12 500, 50 000, 100 000).
@export var critical_rates: Array[int] = [0, 6250, 12500, 50000, 100000]
@export var critical_factor := 1.5

@export_group("Statuses")
## A paralysed Pokémon's speed, times this (0.5).
@export var paralysis_speed := 0.25
## The percent chance a paralysed Pokémon cannot act.
@export var paralysis_chance := 25
## Poison and burn take max HP / this each turn (burn: 16).
@export var poison_fraction := 8
@export var burn_fraction := 8
## Toxic takes max HP × n / this, n growing each turn.
@export var toxic_fraction := 16
## A burnt Pokémon's physical damage, times this.
@export var burn_damage := 0.5
## Sleep's count drawn from `sleep_min` to `sleep_max`, one less each try to
## act: asleep `sleep_min - 1` to `sleep_max - 1` turns (2 to 4: 1 to 3).
@export var sleep_min := 2
@export var sleep_max := 5
## The percent chance a frozen Pokémon thaws at each try to act.
@export var thaw_chance := 20
## Confusion's turns, drawn from `confusion_min` to `confusion_max`.
@export var confusion_min := 2
@export var confusion_max := 5
## The percent chance a confused Pokémon hurts itself (33).
@export var confusion_chance := 50
## The power of the blow a confused Pokémon gives itself.
@export var confusion_power := 40

@export_group("Running away")
## `rand(256) < speed × flee_speed / (foe's speed / 4) + flee_try × tries`.
@export var flee_speed := 32
@export var flee_try := 30
## A story flag that keeps the player from running away, cleared once the
## battle ends (the reference's switch 41); empty: none.
@export var no_escape_flag := ""

@export_group("Screen")
## The battle screen's key (an action of the input map) held to play it
## `fast_factor` times faster: the reference's HOME. Empty: none.
@export var fast_action := ""
@export var fast_factor := 4.0
## A message in the battle's box goes on by itself after these seconds
## (the reference's 120 frames).
@export var message_seconds := 2.0

@export_group("Struggle")
## A Pokémon struggling loses max HP / this.
@export var struggle_recoil := 4


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if random_min < 1 or random_max < random_min:
		problems.append("random_min to random_max must be 1 or more and in order, got %d to %d; using 85 to 100" % [random_min, random_max])
		random_min = 85
		random_max = 100
	if critical_rates.is_empty():
		problems.append("critical_rates must not be empty; using the reference's")
		critical_rates.assign([0, 6250, 12500, 50000, 100000])
	for name: String in ["poison_fraction", "burn_fraction", "toxic_fraction", "struggle_recoil"]:
		if int(get(name)) < 1:
			problems.append("%s must be 1 or more, got %d; using its default" % [name, int(get(name))])
			set(name, 4 if name == "struggle_recoil" else (16 if name == "toxic_fraction" else 8))
	if sleep_min < 1 or sleep_max < sleep_min:
		problems.append("sleep_min to sleep_max must be 1 or more and in order, got %d to %d; using 2 to 5" % [sleep_min, sleep_max])
		sleep_min = 2
		sleep_max = 5
	if confusion_min < 1 or confusion_max < confusion_min:
		problems.append("confusion_min to confusion_max must be 1 or more and in order, got %d to %d; using 2 to 5" % [confusion_min, confusion_max])
		confusion_min = 2
		confusion_max = 5
	if fast_factor <= 0.0:
		problems.append("fast_factor must be positive, got %s; using 4" % fast_factor)
		fast_factor = 4.0
	if message_seconds < 0.0:
		problems.append("message_seconds cannot be negative, got %s; using 2" % message_seconds)
		message_seconds = 2.0
	return problems
