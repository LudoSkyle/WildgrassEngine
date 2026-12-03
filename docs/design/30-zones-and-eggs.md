# Feature 30 — The sample's zones, the egg's pictures

Status: agreed (Ludovic, 03/12); steps 1 and 2 implemented.

Two gaps the Studio sample shows today.
- **Zones:** it has no zones. No banner names the place on arrival, and the
  summary's memo says where a Pokémon was met with no place's name. Its
  maps already name their zone (`WgMap.zone`, `zone_5`); what is missing is
  the zones themselves.
- **Eggs:** an egg shows its species' icon and front picture, where the
  reference shows an egg.

## 1. Zones written by the import

- `StudioData.write_zones()`, called by `import_data.gd`: each zone of
  `Data/Studio/zones/` becomes `res://zones/<dbSymbol>.tres`, a `WgZone`.
  - Its name is the key `zone.<dbSymbol>.name`, with its words in
    `locale/data.csv` from Studio's line (file `100010`, line `id`), as
    items' and species' names are written.
  - Its banner is `panel_<panelId>`.
  - The import writes over a zone already there, as it does species.
- What the game does not use yet stays in Studio, read with its feature:
  - `wildGroups`: wild encounters, next;
  - `isFlyAllowed`, `isWarpDisallowed`, `warp`: Fly, Dig and Teleport;
  - `worldmaps`, `position`: the town map;
  - `forcedWeather`: nothing reads it yet, though feature 18's table says
    the map importer does (the sample's are all empty). That table is
    corrected.
- **Without a banner.** A Studio zone with `panelId` 0 shows none. The
  engine has no way to say so today: a zone with a name always shows its
  banner. `WgZone` gains `shows_banner` (true). Studio's `panelId` 0 sets
  it false, both in the Studio layer and in the import. The name still
  serves the summary's memo.

## 2. The banner as Studio draws it

`WgStudioLocationBanner`, `studio/look/`, pointed to by
`wildgrass/screens/location_banner`, as the reference's `UI::MapPanel`.
- **Background:** the windowskin `panel_<id>`, else `pannel_<id>` (the
  sample's are spelt so), from the look's windowskins folder. The import
  copies them already.
- **Name:** centred on the background, 2 px up, in colour 10. In the
  reference, a Studio colour code in the name (`\c[n]`) gives another
  colour; none of the sample's 18 names has one. The banner reads it as
  the reference does; elsewhere (the memo) a name is shown as written.
- **Movement:**
  - it starts at (2, -30), once no transition covers the map;
  - it moves down 32 px in 0.54 s, a pixel at a time;
  - it stays 1.5 s, then moves back up the same way.
- **When:** the engine's rule stays. The banner shows when the name differs
  from the last one shown, and again on the first map after the title (the
  reference's after loading a save). The reference shows it whenever the
  zone changes, so two zones of the same name show it twice. The main
  games don't, and we don't either.
- **Over the pictures.** The reference draws it above the event pictures
  (z 5000 in the pictures' viewport); ours is on the screens' layer, above
  them too. The introduction's zone, `zone_0`, is a name of dashes with a
  panel: Studio shows "——————" as the introduction starts, and so do we.
- **Ready at the start.** Its windowskins are read by `_prepare`, as the
  look's screens do, so its first showing (the Hub's arrival, which the
  `smooth` judge measures) reads nothing. The screens registry now
  prepares the banner's scene too (a `WgLocationBanner`, no screen), and
  the zones give it the config registry (`WgLocationBanner.config`).
- Not checked against a capture of Studio yet: the `play` judge checks its
  words, place and times; a capture comes when the sample shows it.

## 3. The egg's pictures

- `WgSpeciesForm.pictures` gains two kinds: `egg_icon` and `egg_front`.
  - The Studio layer reads them from `resources.iconEgg` and
    `resources.egg` (`pokeicon/egg`, `pokefront/egg_490` for Manaphy).
  - The import copies them with the others.
- `WgPokemon.picture(kind)`: the picture of `kind` for this Pokémon, as its
  form, shininess and gender want.
  - An egg asks for the egg's kind instead: `egg_icon` for `icon`,
    `egg_front` for `front`.
  - A form with no egg picture takes the game's egg: the `pokemon`
    config's `egg_pictures` (`{icon, front}`, none by default). With none
    at all, an egg shows no picture rather than its species, which would
    give away what hatches.
  - A shiny egg shows the plain egg. The reference reads the front from
    the shiny folder; the sample's two files are the same, and an egg
    should not tell it is shiny.
  - The egg icon is one drawing, 32×32: it does not move on the party
    screen, as in the reference.
- The screens ask the Pokémon, not its form: the party place's icon, the
  summary's front picture, Studio's summary, the level-up window. The
  engine ships no egg picture: a game gives its own, as for every picture.
- **The reference's other names.** It also tries `egg_<id>_<form>`,
  `egg_<id>`, `egg_<name>`… when a species gives no egg picture. The
  sample's species all give one (`egg`, or `egg_490`). The Studio layer
  does the same: an empty `iconEgg` tries those names, then `egg`.
- **The sample:** the import copies the egg pictures; the `species` judge
  counts them among the pictures copied.

## Where the reference is wrong, and what we do

| The reference | We do |
|---|---|
| Two zones of one name show the banner twice. | Once, as the main games. |
| Its first zone is a name of dashes for the introduction's map, with a panel. | The same: the import writes what Studio has. |
| A shiny egg's front picture comes from the shiny folder. | The plain egg: an egg does not tell. |

## In three PRs

1. The zones written by the import, `shows_banner`.
2. Studio's banner, pointed to by the sample.
3. The egg's pictures.

## Not here

- The town map and its zones, Fly, Dig and Teleport, visited zones.
- The egg's summary: how soon it hatches. It comes with eggs hatching.

## Tests

- **The import:** zones written with their names in two languages, the
  banner style, `shows_banner` false for panel 0.
- **The banner:** the Studio look's background, its name and colour,
  positions over time, `pannel_` found.
- **Eggs:** pictures of an egg and of a hatched Pokémon on the party place
  and the summary, the fallback.
- **The sample:**
  - the `play` judge sees the banner on arrival at the Hub, in Studio's
    words;
  - the summary's memo says where the Pokémon was met;
  - an egg shows the egg icon.
