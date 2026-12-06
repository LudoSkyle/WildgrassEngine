## Stops every effect playing.
class_name WgEventStopEffects
extends WgEventCommand


func run(running: _Run) -> bool:
	var audio: WgAudioService = running.events.audio
	if audio != null:
		audio.stop_effects()
	return true
