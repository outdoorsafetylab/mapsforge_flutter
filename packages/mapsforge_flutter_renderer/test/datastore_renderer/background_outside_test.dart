import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mapsforge_flutter_core/model.dart';
import 'package:mapsforge_flutter_core/projection.dart';
import 'package:mapsforge_flutter_core/utils.dart';
import 'package:mapsforge_flutter_renderer/offline_renderer.dart';
import 'package:mapsforge_flutter_renderer/src/ui/tile_picture.dart';
import 'package:mapsforge_flutter_renderer/src/util/image_helper.dart';
import 'package:mapsforge_flutter_rendertheme/rendertheme.dart';

/// A datastore that covers [box] only, up to zoom level 12, like a map file.
class _BoundedDatastore extends MemoryDatastore {
  _BoundedDatastore(this.box);

  final BoundingBox box;

  @override
  Future<bool> supportsTile(Tile tile) async =>
      tile.zoomLevel <= 12 && tile.getBoundingBox().intersects(box);

  /// Calls of [getBoundingBox] on this instance (not on a copy in an isolate).
  int boundingBoxCalls = 0;

  @override
  Future<BoundingBox> getBoundingBox() async {
    ++boundingBoxCalls;
    return box;
  }
}

String _theme(String outside) =>
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<rendertheme xmlns="http://mapsforge.org/renderTheme" version="5" map-background="#FFFFFF" $outside>'
    '<rule e="way" k="natural" v="water"><area fill="#0000FF"/></rule>'
    '</rendertheme>';

Future<Rendertheme> _rendertheme(String outside) async =>
    RenderThemeBuilder.createFromString(_theme(outside));

Future<ByteData> _pixels(TilePicture picture) async {
  ui.Image image =
      picture.getImage() ?? await picture.getPicture()!.toImage(256, 256);
  return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
}

/// RGBA of the pixel at x, y.
List<int> _at(ByteData data, int x, int y) {
  int i = (y * 256 + x) * 4;
  return [for (int k = 0; k < 4; k++) data.getUint8(i + k)];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => MapsforgeSettingsMgr().tileSize = 256);

  // the map: one degree square, with water over all of it
  final box = const BoundingBox(46.0, 17.0, 47.0, 18.0);
  _BoundedDatastore datastore() => _BoundedDatastore(box)
    ..addWay(
      Way(
        0,
        const [Tag('natural', 'water')],
        [
          [
            LatLong(45.5, 16.5),
            LatLong(47.5, 16.5),
            LatLong(47.5, 18.5),
            LatLong(45.5, 18.5),
            LatLong(45.5, 16.5),
          ],
        ],
        null,
      ),
    );
  const int zoom = 9;
  final projection = MercatorProjection.fromZoomlevel(zoom);

  testWidgets('a tile outside the map is filled with map-background-outside', (
    tester,
  ) async {
    await tester.runAsync(() async {
      DatastoreRenderer renderer = DatastoreRenderer(
        datastore(),
        await _rendertheme('map-background-outside="#FF00FF00"'),
        useIsolateReader: false,
      );
      Tile tile = Tile(
        projection.longitudeToTileX(10),
        projection.latitudeToTileY(40),
        zoom,
        0,
      );
      JobResult result = await renderer.executeJob(JobRequest(tile));
      expect(result.result, JOBRESULT.NORMAL);
      ByteData data = await _pixels(result.picture!);
      expect(_at(data, 128, 128), [0, 255, 0, 255]);
      renderer.dispose();
    });
  });

  testWidgets(
    'without map-background-outside a tile outside the map stays unsupported',
    (tester) async {
      await tester.runAsync(() async {
        DatastoreRenderer renderer = DatastoreRenderer(
          datastore(),
          await _rendertheme(''),
          useIsolateReader: false,
        );
        Tile tile = Tile(
          projection.longitudeToTileX(10),
          projection.latitudeToTileY(40),
          zoom,
          0,
        );
        JobResult result = await renderer.executeJob(JobRequest(tile));
        expect(result.result, JOBRESULT.UNSUPPORTED);
        renderer.dispose();
      });
    },
  );

  testWidgets(
    'the part of an edge tile outside the map is filled, the rest is drawn',
    (tester) async {
      await tester.runAsync(() async {
        DatastoreRenderer renderer = DatastoreRenderer(
          datastore(),
          await _rendertheme('map-background-outside="#FF00FF00"'),
          useIsolateReader: false,
        );
        // the tile with the map's south-west corner
        Tile tile = Tile(
          projection.longitudeToTileX(17.0),
          projection.latitudeToTileY(46.0),
          zoom,
          0,
        );
        PixelProjection pixels = PixelProjection(zoom);
        Mappoint leftUpper = pixels.getLeftUpper(tile);
        int west = (pixels.longitudeToPixelX(17.0) - leftUpper.x).round();
        int south = (pixels.latitudeToPixelY(46.0) - leftUpper.y).round();
        expect(west, inInclusiveRange(10, 245));
        expect(south, inInclusiveRange(10, 245));
        JobResult result = await renderer.executeJob(JobRequest(tile));
        expect(result.result, JOBRESULT.NORMAL);
        ByteData data = await _pixels(result.picture!);
        // inside: the water
        expect(_at(data, west + 5, south - 5), [0, 0, 255, 255]);
        // west of the map, and south of it: the outside colour, over the water
        expect(_at(data, west - 5, south - 5), [0, 255, 0, 255]);
        expect(_at(data, west + 5, south + 5), [0, 255, 0, 255]);
        renderer.dispose();
      });
    },
  );

  testWidgets(
    'a tile in the map at a zoom level it does not cover stays unsupported',
    (tester) async {
      await tester.runAsync(() async {
        DatastoreRenderer renderer = DatastoreRenderer(
          datastore(),
          await _rendertheme('map-background-outside="#FF00FF00"'),
          useIsolateReader: false,
        );
        final projection14 = MercatorProjection.fromZoomlevel(14);
        Tile tile = Tile(
          projection14.longitudeToTileX(17.5),
          projection14.latitudeToTileY(46.5),
          14,
          0,
        );
        JobResult result = await renderer.executeJob(JobRequest(tile));
        expect(result.result, JOBRESULT.UNSUPPORTED);
        renderer.dispose();
      });
    },
  );

  testWidgets(
    'a transparent map-background-outside clears what was drawn outside the map',
    (tester) async {
      await tester.runAsync(() async {
        DatastoreRenderer renderer = DatastoreRenderer(
          datastore(),
          await _rendertheme('map-background-outside="#00FFFFFF"'),
          useIsolateReader: false,
        );
        Tile tile = Tile(
          projection.longitudeToTileX(17.0),
          projection.latitudeToTileY(46.0),
          zoom,
          0,
        );
        PixelProjection pixels = PixelProjection(zoom);
        Mappoint leftUpper = pixels.getLeftUpper(tile);
        int west = (pixels.longitudeToPixelX(17.0) - leftUpper.x).round();
        int south = (pixels.latitudeToPixelY(46.0) - leftUpper.y).round();
        JobResult result = await renderer.executeJob(JobRequest(tile));
        ByteData data = await _pixels(result.picture!);
        expect(_at(data, west + 5, south - 5), [0, 0, 255, 255]);
        expect(_at(data, west - 5, south - 5)[3], 0);
        expect(_at(data, west + 5, south + 5)[3], 0);
        renderer.dispose();
      });
    },
  );

  testWidgets(
    'with the reader in an isolate, the bounding box comes from there',
    (tester) async {
      await tester.runAsync(() async {
        _BoundedDatastore store = datastore();
        DatastoreRenderer renderer = DatastoreRenderer(
          store,
          await _rendertheme('map-background-outside="#FF00FF00"'),
          useIsolateReader: true,
        );
        Tile outside = Tile(
          projection.longitudeToTileX(10),
          projection.latitudeToTileY(40),
          zoom,
          0,
        );
        JobResult result = await renderer.executeJob(JobRequest(outside));
        expect(_at(await _pixels(result.picture!), 128, 128), [0, 255, 0, 255]);
        Tile edge = Tile(
          projection.longitudeToTileX(17.0),
          projection.latitudeToTileY(46.0),
          zoom,
          0,
        );
        PixelProjection pixels = PixelProjection(zoom);
        Mappoint leftUpper = pixels.getLeftUpper(edge);
        int west = (pixels.longitudeToPixelX(17.0) - leftUpper.x).round();
        int south = (pixels.latitudeToPixelY(46.0) - leftUpper.y).round();
        ByteData data = await _pixels(
          (await renderer.executeJob(JobRequest(edge))).picture!,
        );
        expect(_at(data, west + 5, south - 5), [0, 0, 255, 255]);
        expect(_at(data, west - 5, south - 5), [0, 255, 0, 255]);
        // read in the reader isolate, from its copy of the datastore
        expect(store.boundingBoxCalls, 0);
        renderer.dispose();
      });
    },
  );

  testWidgets('the placeholder for a tile without data draws nothing', (
    tester,
  ) async {
    await tester.runAsync(() async {
      TilePicture picture = await ImageHelper().createNoDataBitmap();
      ByteData data = await _pixels(picture);
      expect(data.buffer.asUint8List().every((b) => b == 0), isTrue);
    });
  });
}
