## What shows over a character a while (feature 22, step 6), as the
## reference's particles: an emotion, dust, a splash. Its three states, each
## a `WgParticleState`; shown by `Wildgrass.particles.show()`, it enters,
## stays while its character stays on its cell, then leaves.
class_name WgParticle
extends Resource

@export var enter: WgParticleState
@export var stay: WgParticleState
@export var leave: WgParticleState


## The state named `state_name`, or null.
func state(state_name: StringName) -> WgParticleState:
	match state_name:
		&"enter":
			return enter
		&"stay":
			return stay
		&"leave":
			return leave
	return null
