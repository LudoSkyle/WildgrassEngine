# The Studio layer: what is left

The rest is built and stated in [the spec](../spec/studio.md); the original design is [archived](archive/10b-studio-layer.md).

## The introduction map

Studio's `introMovieMapId` (`scene_title_config`): a map played as an
introduction. The layer does not read it yet; a key the engine has no use
for is read when its feature comes, here with the maps. Design 11 lists the
same key with the title.

## Studio's screen to change the keys

Studio's screen to change the keys (F1) is a feature of its own: the
player changes the keys in the game. The gamepad's buttons stay Godot's.
