# Evidence for "labels collide with the box they are painted in"

Comparison images for the pull request to mikes222/mapsforge_flutter, and the scripts that made them. Not meant to be merged anywhere.

Files named `*-master.png` are rendered with upstream master f1d0a193, `*-pr.png` with the pull request's branch. The others put the two side by side, master on the left (some are cropped).

- `images/crop-kyoto.png`
- `images/crop-osaka.png`
- `images/kyoto-z15-master.png`
- `images/kyoto-z15-pr.png`
- `images/osaka-z14-master.png`
- `images/osaka-z14-pr.png`
- `images/tokyo-z13-master.png`
- `images/tokyo-z13-pr.png`

## Regenerating

1. Download OpenAndroMaps Japan (`Japan_oam.osm.map`) and the Elevate theme (`Elevate.zip`, unzip it) from https://www.openandromaps.org.
2. Check out mapsforge_flutter twice: at master and at the pull request's branch.
3. Run `./regenerate.sh <master checkout> <pr checkout> <Japan_oam.osm.map> <Elevate.xml> <out dir>`. It renders with `render_test.dart` on both checkouts.
4. `python3 compose.py A.png B.png OUT.png [x y w h] [scale]` puts two images side by side, with an optional crop (needs Pillow).

`flutter test` has no fonts and draws every letter as a box, so a text shows as a row of boxes where it is painted.
