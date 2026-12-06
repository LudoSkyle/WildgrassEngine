## Keeps the music and ambience playing, for a `WgEventRestoreSound`.
class_name WgEventMemorizeSound
extends WgEventCommand


func run(running: _Run) -> bool:
	var audio: WgAudioService = running.events.audio
	if audio != null:
		audio.memorize()
	return true
