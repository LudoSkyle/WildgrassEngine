## RPG Maker's Change Battle BGM (feature 24): the music battles will play,
## kept by the save (`Wildgrass.audio.battle_music`); no battle plays it yet.
class_name WgEventBattleMusic
extends WgEventCommand

@export var music: StringName = &""
@export var volume := 1.0
@export var pitch := 1.0


func run(running: _Run) -> bool:
	var audio: Object = running.events.get(&"audio")
	if audio != null:
		audio.set(&"battle_music", {"name": music, "volume": volume, "pitch": pitch})
	return true
