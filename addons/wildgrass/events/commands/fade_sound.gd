## Fades the music or the ambience out over `seconds` (0: at once). The list
## goes on.
class_name WgEventFadeSound
extends WgEventCommand

enum Kind { MUSIC, AMBIENCE }

@export var kind := Kind.MUSIC
@export var seconds := 0.0


func run(running: _Run) -> bool:
	var audio: WgAudioService = running.events.audio
	if audio != null:
		if kind == Kind.MUSIC:
			audio.fade_music(seconds)
		else:
			audio.fade_ambience(seconds)
	return true
