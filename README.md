# Evidence for "fill the area outside the map with map-background-outside"

Comparison images for the pull request to mikes222/mapsforge_flutter, and the scripts that made them. Not meant to be merged anywhere.

- `images/maldives-sw-z9.png`: master f1d0a193 on the left, the pull request on the right.
- `images/maldives-sw-z9-master.png`, `images/maldives-sw-z9-pr.png`: the full 3×3-tile renderings.

## Regenerating

1. Download OpenAndroMaps Maldives (`Maldives_oam.osm.map`) and the Elevate theme (`Elevate.zip`, unzip it) from https://www.openandromaps.org.
2. Check out mapsforge_flutter twice: at master and at the pull request's branch.
3. Run `./regenerate.sh <master checkout> <pr checkout> <Maldives_oam.osm.map> <Elevate.xml> <out dir>`. It renders with `render_test.dart` on both checkouts.
4. `compose_test.dart` puts the two images side by side (`LEFT`, `RIGHT`, `OUT`, optional `CROP=x,y,w,h`).

`render_test.dart` renders with `DatastoreRenderer` at a 512 px tile size (device scale factor 2), on top of the theme's `map-background`, and draws `ImageHelper`'s placeholder where a tile has no picture, as `TileJobQueue` does. Captions and path texts are removed from the theme, because `flutter test` has no fonts and draws every letter as a box. For the same reason the placeholder's "No data available" shows as red boxes.
