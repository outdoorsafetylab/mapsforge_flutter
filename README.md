# Evidence for "stylemenu overlays are off unless the theme enables them"

Comparison images for the pull request to mikes222/mapsforge_flutter, and the scripts that made them. Not meant to be merged anywhere.

Files named `*-master.png` are rendered with upstream master f1d0a193, `*-pr.png` with the pull request's branch. The others put the two side by side, master on the left (some are cropped).

- `images/fuchu-z15-master.png`
- `images/fuchu-z15-pr.png`
- `images/okayama-z16-master.png`
- `images/okayama-z16-pr.png`
- `images/okayama-z16.png`
- `images/sbs-fuchu-z15.png`
- `images/sbs-okayama-z16.png`

## Regenerating

1. Download OpenAndroMaps Japan (`Japan_oam.osm.map`) and the Elevate theme (`Elevate.zip`, unzip it) from https://www.openandromaps.org.
2. Check out mapsforge_flutter twice: at master and at the pull request's branch.
3. Run `./regenerate.sh <master checkout> <pr checkout> <Japan_oam.osm.map> <Elevate.xml> <out dir>`. It renders with `render_test.dart` on both checkouts.
4. `python3 compose.py A.png B.png OUT.png [x y w h] [scale]` puts two images side by side, with an optional crop (needs Pillow).

`flutter test` has no fonts and draws every letter as a box, so a text shows as a row of boxes where it is painted.
