## One state of a particle (feature 22, step 6): `enter`, `stay` or `leave`.
## It lasts `ticks` of RPG Maker's 60 a second, doing on each the action
## of `actions` at its index, if any; once over, the particle goes to its
## next state, or again from its first tick (`loop`), or ends.
class_name WgParticleState
extends Resource

@export var ticks := 1
@export var loop := false
## One Dictionary or null per tick; the keys, done in this order:
## - `state`: the state it goes to from the next tick (`&"leave"`…);
## - `zoom`: its scale (1: as drawn);
## - `texture`: its picture, whole, its foot on its place;
## - `place`: `&"center"`, the foot of the cell it was shown on;
##   `&"grass"`, the same, under its character standing above its foot;
##   `&"character"`, its character's foot, following it;
## - `angle`: degrees, counterclockwise;
## - `z`: drawn as if this many pixels lower than its character (over
##   what stands below);
## - `z_index`: its canvas depth, in place of its character's: under the
##   map's tiles when below theirs, seen through their clear pixels;
## - `offset_y`, `offset_x`: raised, moved left, pixels (the options'
##   added);
## - `opacity`: 0 to 255;
## - `sound`: an effect played, its name, or [name, volume (0 to 100),
##   pitch (100: as recorded)]; `player_sound`: only on the player;
## - `wait`: ticks it stands still, its counter too;
## - `chara`: its picture is a character sheet, the cell its character
##   shows;
## - `rect`: the part of its picture shown (`Rect2i`), its foot on its place.
@export var actions: Array = []
