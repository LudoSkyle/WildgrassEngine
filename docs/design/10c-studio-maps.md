# Studio maps: what is left

The rest is built and stated in [the spec](../spec/studio-maps.md); the original design is [archived](archive/10c-studio-maps.md).

## Links turned off, and older overlapping links

Studio has a switch turning every map link off, and a display setting for
its older links, where neighbours share a three-tile strip. The importer
reads neither: a map's links are always shown, side by side.

## A map's music at its own volume and pitch

Studio's `bgm` and `bgs` give a `volume` and a `pitch`. The importer copies
the file, plays it at 100, and reports any other value as a problem. Left:
the map's music and ambience played at their own volume and pitch.

## Importing from the editor, and only what changed

- The editor's menu to import a Studio project from Godot; today the import
  is a command line (`import_maps.gd`).
- Importing again only the maps that changed, by the `sha1` of the `.tmx`
  that Studio keeps. Today every map named is written again.
