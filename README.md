# Evidence for "keep the proportions of a bitmap given only one side"

Comparison images for the pull request to mikes222/mapsforge_flutter, and the script that made them. Not meant to be merged anywhere.

- `images/kyushu-z9.png`, `images/fuchu-z15-stations.png`, `images/fuchu-z16-patterns.png` (and the earlier `images/fuchu-z14.png`): master 9c1e527b on the left, the pull request on the right (crops).
- `images/*-full.png`: the full 3×3-tile renderings.

## Regenerating

1. Download OpenAndroMaps Japan (`Japan_oam.osm.map`) and the Elevate theme (`Elevate.zip`, unzip it) from https://www.openandromaps.org.
2. Check out mapsforge_flutter next to `symbol_size_evidence/` (see `dependency_overrides` in its `pubspec.yaml`), at master or at the pull request's branch.
3. Run:

```
cd symbol_size_evidence
flutter pub get
MAP=/path/to/Japan_oam.osm.map THEME=/path/to/elevate/Elevate.xml OUT=/path/to/out LABEL=master \
  flutter test test/render_test.dart
```

Switch the checkout to the other branch and run it again with another `LABEL`.

The script renders with `DatastoreRenderer` at a 512 px tile size (device scale factor 2). Before parsing, it removes two things from the theme:

- `<hillshading …/>`, which master does not accept (mikes222/mapsforge_flutter#153).
- Captions and path texts, because `flutter test` has no fonts and draws every letter as a box.
