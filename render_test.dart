// Renders a 3x3 block of tiles of a map file with a theme and writes it as a PNG.
// Used to make comparison images for a pull request; not part of it.
//
//   MAP=/path/Japan_oam.osm.map THEME=/path/elevate/Elevate.xml OUT=/path/out \
//   LAT=35.36 LON=138.73 ZOOM=15 NAME=fuji LABEL=master flutter test test/render_test.dart
//
// MAP_BACKGROUND=1 paints the theme's map-background behind the tiles, as an app's map view does.
// Without LAT/LON the block is centred on the south-west corner of the map's bounding box.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mapsforge_flutter_core/model.dart';
import 'package:mapsforge_flutter_core/projection.dart';
import 'package:mapsforge_flutter_core/utils.dart';
import 'package:mapsforge_flutter_mapfile/mapfile.dart';
import 'package:mapsforge_flutter_renderer/cache.dart';
import 'package:mapsforge_flutter_renderer/offline_renderer.dart';
import 'package:mapsforge_flutter_renderer/ui.dart';
import 'package:mapsforge_flutter_renderer/src/util/image_helper.dart';
import 'package:mapsforge_flutter_rendertheme/rendertheme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;

  testWidgets(env['NAME'] ?? 'render', (tester) async {
    await tester.runAsync(() async {
      MapsforgeSettingsMgr().setDeviceScaleFactor(2);
      MapsforgeSettingsMgr().tileSize = 512;
      final theme = File(env['THEME']!);
      SymbolCacheMgr().symbolCache = FileSymbolCache();
      SymbolCacheMgr().addLoader('file:', ImageFileLoader(pathPrefix: '${theme.parent.path}/'));
      // flutter test has no fonts and draws every letter as a box, so text is left out.
      final xml = (await theme.readAsString()).replaceAll(RegExp(r'<(caption|pathText)\b[^>]*/>'), '');
      final rendertheme = RenderThemeBuilder.createFromString(xml);
      final mapfile = await Mapfile.createFromFile(filename: env['MAP']!);
      final renderer = DatastoreRenderer(mapfile, rendertheme, useSeparateLabelLayer: false, useIsolateReader: false);
      final zoom = int.parse(env['ZOOM']!);
      double lat, lon;
      if (env['LAT'] != null) {
        lat = double.parse(env['LAT']!);
        lon = double.parse(env['LON']!);
      } else {
        final box = await mapfile.getBoundingBox();
        lat = box.minLatitude;
        lon = box.minLongitude;
      }
      final projection = PixelProjection(zoom);
      final cx = projection.longitudeToTileX(lon), cy = projection.latitudeToTileY(lat);
      final size = projection.tileSize.round();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      if (env['MAP_BACKGROUND'] == '1') {
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, size * 3.0, size * 3.0),
          ui.Paint()..color = ui.Color(rendertheme.getMapBackground() ?? 0xFFF8F8F8),
        );
      }
      final sw = Stopwatch()..start();
      for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
          final result = await renderer.executeJob(JobRequest(Tile(cx + dx, cy + dy, zoom, 0)));
          // like TileJobQueue: the placeholder where the renderer gives no picture
          final TilePicture picture = result.picture ?? await ImageHelper().createNoDataBitmap();
          final ui.Image image = picture.getImage() ?? picture.getPicture()!.toImageSync(size, size);
          canvas.drawImage(image, ui.Offset((dx + 1) * size.toDouble(), (dy + 1) * size.toDouble()), ui.Paint());
          image.dispose();
          picture.dispose();
        }
      }
      print('TIMING ${env['LABEL']} ${env['NAME']} 9 tiles ${sw.elapsedMilliseconds} ms');
      final out = await recorder.endRecording().toImage(size * 3, size * 3);
      final ByteData png = (await out.toByteData(format: ui.ImageByteFormat.png))!;
      File('${env['OUT']}/${env['NAME'] ?? 'render'}-${env['LABEL']}.png').writeAsBytesSync(png.buffer.asUint8List());
      renderer.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
