## The `audio` config: the crossfade, the folders and buses of each kind of
## sound, and the named sounds the engine and the game play.
class_name WgAudioConfig
extends WgConfig

## The roles the engine plays itself; all silent by default.
const ROLES: Dictionary[String, String] = {
	"cursor": "effect",
	"confirm": "effect",
	"cancel": "effect",
	"menu": "effect",
	"talk": "effect",
	"buzzer": "effect",
	"bump": "effect",
	"jump": "effect",
	"door": "effect",
	"buy": "effect",
	"pc_on": "effect",
	"pc_off": "effect",
	"save": "jingle",
	"item": "jingle",
	"key_item": "jingle",
	"tm": "jingle",
	"berry": "jingle",
	"level_up": "jingle",
	"evolve": "music",
	"evolved": "music",
	"egg_move": "effect",
	"battle_start": "effect",
	"wild_battle": "music",
	"wild_victory": "music",
	"trainer_battle": "music",
	"trainer_victory": "music",
	"trainer_eye": "music",
	"exclamation": "effect",
	"send_out": "effect",
	"ball_open": "effect",
	"shiny": "effect",
	"recall": "effect",
	"faint": "effect",
	"stat_rise": "effect",
	"stat_fall": "effect",
	"move_effective": "effect",
	"move_very_effective": "effect",
	"move_not_very_effective": "effect",
	"escape": "effect",
	"experience_gain": "effect",
	"caught": "jingle",
	"ball_bounce": "effect",
	"ball_shake": "effect",
	"ball_caught": "effect",
	"ball_break": "effect",
	"ball_deflect": "effect",
	"critical_capture": "effect",
	"mega_evolve": "effect",
	"surf": "music",
	"bike": "music",
	"acro_bike": "music",
	"hall_of_fame": "music",
	"hall_of_fame_sound": "effect",
	"radar_grass": "effect",
	"radar_shiny": "effect",
}

## A crossfade, in seconds.
@export var fade_seconds := 1.0
## Walking into something sounds again this often while it goes on.
@export var bump_seconds := 0.3
## Each kind's folder, inside paths `audio`.
@export var folders: Dictionary[String, String] = {
	"music": "music", "ambience": "ambience", "jingles": "jingles", "effects": "effects"
}
## Each kind's audio bus.
@export
var buses: Dictionary[String, String] = {"music": "Music", "effects": "Effects", "cries": "Cries"}
## role -> `{kind, name, volume, pitch}`; volume and pitch in percent.
@export var sounds: Dictionary[String, Dictionary] = _silent_roles()


static func _silent_roles() -> Dictionary[String, Dictionary]:
	var roles: Dictionary[String, Dictionary] = {}
	for role: String in ROLES:
		roles[role] = {"kind": ROLES[role], "name": ""}
	return roles


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if fade_seconds < 0.0:
		problems.append("fade_seconds cannot be negative, got %s; using 0" % fade_seconds)
		fade_seconds = 0.0
	for role: String in sounds.keys():
		if str(sounds[role].get("kind", "")) not in ["music", "ambience", "jingle", "effect"]:
			problems.append(
				"sounds.%s: kind must be music, ambience, jingle or effect; left out" % role
			)
			sounds.erase(role)
	for role: String in ROLES:
		if not sounds.has(role):
			sounds[role] = {"kind": ROLES[role], "name": ""}
	return problems
