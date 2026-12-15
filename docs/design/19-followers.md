# Followers: what is left

The rest is built and stated in [the spec](../spec/moving.md); the original design is [archived](archive/19-followers.md).

## Surfing, biking, flying

The line is hidden or rides along. This comes with those features.

## Studio's followers

Built: switch 19 is `enabled`, switch 29 `follow_chosen` (Let's Go mode),
variable 19 `pokemon_count`, variable 21 a follower moved by the player's
commands (the `command_player` hook), the party screen's Follow and
Unfollow through `party.add_choice()`, the script words map 015 reads
(STU-130 to STU-132, SCR-085 and SCR-086 in [the spec](../spec/studio.md)).
The engine keeps one service: `WgFollowersService` follows several of the
party, or the one chosen; someone the player leads walks ahead of the line.

Left:

- Variable 18 (people from Studio's actors, from the second) and variable
  20 (the other party's Pokémon): the engine has neither; a script setting
  them is logged.
- While variable 21 is above 0, the reference's line keeps its looks and
  does not step behind the player: here it replays the player's steps;
  only the follower a route moved stays where it was left.
