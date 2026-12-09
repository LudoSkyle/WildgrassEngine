# Story: what is left

The rest is built and stated in the spec ([the story](../spec/story.md), [quests](../spec/event-scripts.md)); the original design is [archived](archive/07-story.md).

## Badges

The badges the player has won, with trainers (gyms come with them). The
reference keeps them in its trainer, not in a variable. Until they come, a
save card's badges and the money lost in battle read the story value that
the `battle` config's `badges_variable` names, empty by default (0 badges);
badges, once made, take its place.
