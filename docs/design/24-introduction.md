# The introduction: what is left

The rest is built and stated in [the spec](../spec/menus.md); the original design is [archived](archive/24-introduction.md).

## The shops

The sample's introduction sets its shops (`add_limited_shop`, the farmer's
Pokémon shop), and RPG Maker's *Shop Processing* (302) opens one. The
engine has no shop: the importer reports them, and they wait for the shops'
feature.

## The player's other looks

`WgPlayerLook` knows the `walk` and `run` sheets (and a pose's). Studio's
`set_appearance_set(base)` reads the reference's `<base>_m_<state>` and
`<base>_f_<state>`; the other states' sheets wait for their features:
cycling, surfing, fishing. Until then `enter_in_fishing_state`,
`leave_fishing_state` and `leave_cycling_state` do nothing: the player
shows as it stands.
