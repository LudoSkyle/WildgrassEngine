## RPG Maker's Change Battle BGM (feature 24): the music battles will play,
## kept by the save (`Wildgrass.audio.battle_music`); wild battles play it.
## With `won`, its Change Battle End ME: the music once a battle is won
## (`Wildgrass.audio.battle_won_music`).
class_name WgEventBattleMusic
extends WgEventCommand

@export var music: StringName = &""
@export var volume := 1.0
@export var pitch := 1.0
## The music of a battle won, not the battle's.
@export var won := false


func run(running: _Run) -> bool:
	var audio: WgAudioService = running.events.audio
	var chosen := {"name": music, "volume": volume, "pitch": pitch}
	if audio != null and won:
		# No name, as the reference: the sounds' own.
		audio.battle_won_music = chosen if not music.is_empty() else {}
	elif audio != null:
		audio.battle_music = chosen
	return true
