## Plays again the music and ambience a `WgEventMemorizeSound` kept.
class_name WgEventRestoreSound
extends WgEventCommand


func run(running: _Run) -> bool:
	var audio: WgAudioService = running.events.audio
	if audio != null:
		audio.restore()
	return true
